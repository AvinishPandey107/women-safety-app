import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:battery_plus/battery_plus.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:vibration/vibration.dart';
import 'package:women_safety_app/model/trusted_contact.dart';
import 'package:women_safety_app/services/ble_sos_relay_service.dart';
import 'package:women_safety_app/services/location_service.dart';
import 'package:women_safety_app/services/safety_settings_service.dart';
import 'package:women_safety_app/services/trusted_contacts_service.dart';

class SosDispatchResult {
  const SosDispatchResult({
    required this.sosId,
    required this.location,
    required this.batteryPercent,
    required this.motionState,
    required this.smsStatus,
    required this.alertSaved,
    required this.warnings,
  });

  final String sosId;
  final LocationSnapshot? location;
  final int batteryPercent;
  final String motionState;
  final String smsStatus;
  final bool alertSaved;
  final List<String> warnings;
}

class SosEndResult {
  const SosEndResult(this.warnings);

  final List<String> warnings;
}

class SosService {
  static const _channel = MethodChannel('women_safety_app/sos');
  static const _activeNotificationId = 4721;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final Battery _battery = Battery();
  final LocationService _locationService = LocationService();

  Future<SosDispatchResult> startSos({required bool testMode}) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw StateError('Sign in before starting an SOS alert.');
    }

    final warnings = <String>[];
    final sosId = _newSosId();
    LocationSnapshot? location;
    try {
      location = await _locationService.getCurrentLocation();
    } catch (error) {
      warnings.add('Location unavailable: $error');
    }

    int batteryPercent = 0;
    try {
      batteryPercent = await _battery.batteryLevel;
    } catch (error) {
      warnings.add('Battery level unavailable: $error');
    }

    final profile = await _readProfile(user.uid, warnings);
    String cachedGuardianEmail = '';
    try {
      final preferences = await SharedPreferences.getInstance();
      cachedGuardianEmail =
          preferences.getString('sos_guardian_email_${user.uid}')?.trim() ?? '';
    } catch (error) {
      warnings.add('Could not read the saved guardian email: $error');
    }
    final profileGuardianEmail = profile['guardianEmail'];
    final guardianEmail =
        profileGuardianEmail is String && profileGuardianEmail.trim().isNotEmpty
        ? profileGuardianEmail.trim()
        : cachedGuardianEmail;
    final profileName = profile['name'];
    final ownerName = profileName is String && profileName.trim().isNotEmpty
        ? profileName.trim()
        : user.displayName ?? 'App user';
    final speedKmh = location?.speedKmh ?? 0;
    final motionState = _classifyMotion(speedKmh);
    final mapUrl = location == null
        ? null
        : 'https://maps.google.com/?q=${location.latitude},${location.longitude}';
    final alertReference = _firestore.collection('sos_alerts').doc(sosId);
    var alertSaved = false;

    if (guardianEmail.isEmpty) {
      warnings.add(
        'Add a guardian email to your profile to enable Guardian Dashboard alerts.',
      );
    } else {
      try {
        await alertReference.set({
          'sosId': sosId,
          'ownerUid': user.uid,
          'ownerName': ownerName,
          'guardianEmail': guardianEmail,
          'status': 'ACTIVE',
          'lat': location?.latitude,
          'lng': location?.longitude,
          'mapUrl': mapUrl,
          'batteryPercent': batteryPercent,
          'motionState': motionState,
          'speedKmh': speedKmh,
          'createdAt': FieldValue.serverTimestamp(),
          'lastUpdatedAt': FieldValue.serverTimestamp(),
          'acknowledgedByGuardian': false,
          'testMode': testMode,
        });
        alertSaved = true;
      } catch (error) {
        warnings.add('Could not save the alert to Firestore: $error');
      }
    }

    await _showActiveNotification(testMode, warnings);
    await _startOfflineBeaconIfEnabled(sosId, warnings);

    final contacts = await _readTrustedContacts(warnings);
    final smsBody = _buildSmsBody(
      testMode: testMode,
      location: location,
      batteryPercent: batteryPercent,
      motionState: motionState,
      speedKmh: speedKmh,
    );
    final smsStatus = await _sendSms(contacts, smsBody, warnings);

    try {
      if (await Vibration.hasVibrator()) {
        await Vibration.vibrate(duration: 90);
      }
    } catch (error) {
      warnings.add('Confirmation vibration unavailable: $error');
    }

    return SosDispatchResult(
      sosId: sosId,
      location: location,
      batteryPercent: batteryPercent,
      motionState: motionState,
      smsStatus: smsStatus,
      alertSaved: alertSaved,
      warnings: List.unmodifiable(warnings),
    );
  }

  Future<bool> verifyPin(String pin) async {
    final configuredPin = await SafetySettingsService().getSosPin();
    return pin == configuredPin;
  }

  Stream<bool> watchGuardianAcknowledgement(String sosId) {
    return _firestore.collection('sos_alerts').doc(sosId).snapshots().map((
      snapshot,
    ) {
      final data = snapshot.data();
      return data?['acknowledgedByGuardian'] == true;
    });
  }

  Future<SosEndResult> endSos(String sosId) async {
    final warnings = <String>[];
    try {
      await _firestore.collection('sos_alerts').doc(sosId).update({
        'status': 'RESOLVED_SAFE',
        'lastUpdatedAt': FieldValue.serverTimestamp(),
      });
    } catch (error) {
      warnings.add('Could not update the Firestore alert: $error');
    }

    if (Platform.isAndroid) {
      try {
        await _channel.invokeMethod<void>('cancelActiveNotification');
      } on PlatformException catch (error) {
        warnings.add(
          'Could not dismiss the SOS notification: ${error.message}',
        );
      }
    }

    try {
      await BleSosRelayService().stopAdvertising();
    } catch (error) {
      warnings.add('Could not stop the Bluetooth beacon: $error');
    }

    return SosEndResult(List.unmodifiable(warnings));
  }

  Future<Map<String, dynamic>> _readProfile(
    String uid,
    List<String> warnings,
  ) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(uid)
          .get(const GetOptions(source: Source.serverAndCache));
      return snapshot.data() ?? <String, dynamic>{};
    } catch (error) {
      warnings.add('Could not load the saved guardian profile: $error');
      return <String, dynamic>{};
    }
  }

  Future<List<TrustedContact>> _readTrustedContacts(
    List<String> warnings,
  ) async {
    try {
      return await TrustedContactsService().getAll();
    } catch (error) {
      warnings.add('Could not load trusted contacts: $error');
      return const [];
    }
  }

  Future<String> _sendSms(
    List<TrustedContact> contacts,
    String body,
    List<String> warnings,
  ) async {
    if (contacts.isEmpty) {
      return 'No trusted contacts are saved; no SMS was sent.';
    }

    if (Platform.isAndroid) {
      try {
        final permission = await Permission.sms.request();
        if (permission.isGranted) {
          final statuses = await _channel.invokeMethod<Map<Object?, Object?>>(
            'sendSms',
            {
              'recipients': contacts
                  .map((contact) => contact.normalizedPhone)
                  .toList(),
              'message': body,
            },
          );
          final sentNumbers = <String>{};
          if (statuses != null) {
            for (final entry in statuses.entries) {
              if (entry.value == true && entry.key != null) {
                sentNumbers.add(entry.key.toString());
              }
            }
          }
          if (sentNumbers.length == contacts.length) {
            return 'SMS submitted to ${contacts.length} trusted contact(s).';
          }
          if (sentNumbers.isNotEmpty) {
            warnings.add(
              'SMS was submitted to some contacts; opening the composer for the rest.',
            );
          } else {
            warnings.add('Native SMS was unavailable; opening the composer.');
          }
          final pendingContacts = contacts
              .where(
                (contact) => !sentNumbers.contains(contact.normalizedPhone),
              )
              .toList();
          return await _openSmsComposer(pendingContacts, body, warnings);
        } else {
          warnings.add(
            'SMS permission was not granted; opening the SMS composer.',
          );
        }
      } on PlatformException catch (error) {
        warnings.add(
          'Direct SMS was unavailable (${error.message}); opening the composer.',
        );
      } catch (error) {
        warnings.add('Direct SMS failed ($error); opening the composer.');
      }
    }

    return _openSmsComposer(contacts, body, warnings);
  }

  Future<String> _openSmsComposer(
    List<TrustedContact> contacts,
    String body,
    List<String> warnings,
  ) async {
    if (contacts.isEmpty) {
      return 'SMS submitted to available contacts; no recipients remain.';
    }

    final recipientList = contacts
        .map((contact) => contact.normalizedPhone)
        .join(';');
    final smsUri = Uri(
      scheme: 'sms',
      path: recipientList,
      queryParameters: {'body': body},
    );
    try {
      final opened = await launchUrl(
        smsUri,
        mode: LaunchMode.externalApplication,
      );
      if (opened) {
        return 'SMS composer opened; review and tap Send.';
      }
      warnings.add('No SMS app could open the emergency message.');
    } catch (error) {
      warnings.add('Could not open the SMS composer: $error');
    }
    return 'SMS could not be sent or composed.';
  }

  Future<void> _showActiveNotification(
    bool testMode,
    List<String> warnings,
  ) async {
    if (!Platform.isAndroid) {
      return;
    }

    try {
      final permission = await Permission.notification.request();
      if (!permission.isGranted) {
        warnings.add(
          'Notification permission is off; SOS status remains visible in the app.',
        );
        return;
      }
      await _channel.invokeMethod<void>('showActiveNotification', {
        'testMode': testMode,
        'notificationId': _activeNotificationId,
      });
    } on PlatformException catch (error) {
      warnings.add('Could not show the SOS notification: ${error.message}');
    } catch (error) {
      warnings.add('Could not show the SOS notification: $error');
    }
  }

  Future<void> _startOfflineBeaconIfEnabled(
    String sosId,
    List<String> warnings,
  ) async {
    try {
      final enabled = await SafetySettingsService().isBleBeaconEnabled();
      final offline = await BleSosRelayService().isOffline();
      if (enabled && offline) {
        await BleSosRelayService().startAdvertising(sosId);
      }
    } catch (error) {
      warnings.add('Offline Bluetooth beacon unavailable: $error');
    }
  }

  String _buildSmsBody({
    required bool testMode,
    required LocationSnapshot? location,
    required int batteryPercent,
    required String motionState,
    required double speedKmh,
  }) {
    final header = testMode ? '[TEST ALERT - NO EMERGENCY]' : 'EMERGENCY SOS';
    final locationLine = location == null
        ? 'Location unavailable'
        : 'Location: https://maps.google.com/?q=${location.latitude},${location.longitude}';
    return '$header\n'
        '$locationLine\n'
        'Battery: $batteryPercent%\n'
        'Motion: $motionState (${speedKmh.toStringAsFixed(1)} km/h)\n'
        'Time: ${DateTime.now().toIso8601String()}';
  }

  String _newSosId() {
    const alphabet =
        'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';
    final random = Random.secure();
    return List.generate(
      10,
      (_) => alphabet[random.nextInt(alphabet.length)],
    ).join();
  }

  String _classifyMotion(double speedKmh) {
    if (speedKmh >= 20) {
      return 'Moving Vehicle';
    }
    if (speedKmh >= 8) {
      return 'Running';
    }
    if (speedKmh >= 2) {
      return 'Walking';
    }
    return 'Stationary';
  }
}
