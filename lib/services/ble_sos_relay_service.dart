import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:flutter_ble_peripheral/flutter_ble_peripheral.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:women_safety_app/services/location_service.dart';

class BleSosRelayService {
  static const serviceUuid = 'bf27730d-860a-4e09-889c-2d8b6a9e0fe7';
  static const manufacturerId = 1234;
  static const _relayCountKey = 'community_ble_relay_count';
  static const _maximumRelayInterval = Duration(seconds: 60);
  static final _instance = BleSosRelayService._();

  factory BleSosRelayService() => _instance;

  BleSosRelayService._();

  final FlutterBlePeripheral _peripheral = FlutterBlePeripheral();
  final Map<String, DateTime> _lastRelayTimes = {};
  StreamSubscription<List<ScanResult>>? _scanSubscription;

  Future<bool> isOffline() async {
    final results = await Connectivity().checkConnectivity();
    return results.length == 1 && results.single == ConnectivityResult.none;
  }

  Future<void> startAdvertising(String sosId) async {
    if (!Platform.isAndroid) {
      throw UnsupportedError('SOS beacon advertising is available on Android.');
    }
    if (!RegExp(r'^[A-Za-z0-9_-]{8,12}$').hasMatch(sosId)) {
      throw const FormatException('The SOS beacon ID must be 8-12 characters.');
    }
    if (!await _peripheral.isSupported) {
      throw StateError('This phone does not support Bluetooth advertising.');
    }

    var permissionState = await _peripheral.hasPermission();
    if (permissionState != PeripheralBluetoothState.granted &&
        permissionState != PeripheralBluetoothState.ready) {
      permissionState = await _peripheral.requestPermission();
      if (permissionState == PeripheralBluetoothState.turnedOff) {
        final enabled = await _peripheral.enableBluetooth();
        if (!enabled) {
          throw StateError(
            'Bluetooth must be turned on to share an SOS beacon.',
          );
        }
      } else if (permissionState != PeripheralBluetoothState.granted &&
          permissionState != PeripheralBluetoothState.ready) {
        throw StateError('Bluetooth advertising permission was not granted.');
      }
    }

    final state = await _peripheral.start(
      advertiseData: const AdvertiseDataCore(serviceUuid: serviceUuid),
      androidSettings: AndroidAdvertiseSettings(
        advertiseSettings: const AdvertiseSettings(connectable: false),
        advertiseResponseData: AndroidAdvertiseData(
          manufacturerId: manufacturerId,
          manufacturerData: Uint8List.fromList(utf8.encode(sosId)),
        ),
      ),
    );
    if (state != PeripheralBluetoothState.ready &&
        state != PeripheralBluetoothState.granted) {
      throw StateError('Bluetooth beacon did not start ($state).');
    }
  }

  Future<void> stopAdvertising() async {
    if (await _peripheral.isAdvertising) {
      await _peripheral.stop();
    }
  }

  Future<int> getRelayCount() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getInt(_relayCountKey) ?? 0;
  }

  Future<void> startCommunityRelay() async {
    if (!Platform.isAndroid) {
      throw UnsupportedError('Community BLE relay is available on Android.');
    }
    if (_scanSubscription != null && FlutterBluePlus.isScanningNow) {
      return;
    }
    await _scanSubscription?.cancel();
    _scanSubscription = null;
    if (!await FlutterBluePlus.isSupported) {
      throw StateError('This phone does not support Bluetooth scanning.');
    }

    final scanPermission = await Permission.bluetoothScan.request();
    final connectPermission = await Permission.bluetoothConnect.request();
    if (!scanPermission.isGranted || !connectPermission.isGranted) {
      throw StateError('Bluetooth scan/connect permission was not granted.');
    }

    final locationPermission = await Geolocator.checkPermission();
    if (locationPermission == LocationPermission.denied ||
        locationPermission == LocationPermission.deniedForever) {
      final granted = await Geolocator.requestPermission();
      if (granted == LocationPermission.denied ||
          granted == LocationPermission.deniedForever) {
        throw StateError('Location permission is needed to forward a relay.');
      }
    }

    await FlutterBluePlus.turnOn();
    _scanSubscription = FlutterBluePlus.onScanResults.listen(
      _handleScanResults,
      onError: (Object error, StackTrace stackTrace) {
        debugPrint('Community BLE scan failed: $error');
      },
    );

    try {
      await FlutterBluePlus.startScan(
        withServices: [Guid(serviceUuid)],
        continuousUpdates: true,
        androidLegacy: true,
      );
    } catch (_) {
      await _scanSubscription?.cancel();
      _scanSubscription = null;
      rethrow;
    }
  }

  Future<void> stopCommunityRelay() async {
    if (FlutterBluePlus.isScanningNow) {
      await FlutterBluePlus.stopScan();
    }
    await _scanSubscription?.cancel();
    _scanSubscription = null;
  }

  void _handleScanResults(List<ScanResult> results) {
    for (final result in results) {
      final hasService = result.advertisementData.serviceUuids.any(
        (uuid) => uuid.toString().toLowerCase() == serviceUuid,
      );
      final bytes = result.advertisementData.manufacturerData[manufacturerId];
      if (!hasService || bytes == null) {
        continue;
      }

      final String sosId;
      try {
        sosId = utf8.decode(bytes, allowMalformed: false);
      } on FormatException {
        continue;
      }
      if (!RegExp(r'^[A-Za-z0-9_-]{8,12}$').hasMatch(sosId)) {
        continue;
      }
      unawaited(_uploadRelay(sosId, result.rssi));
    }
  }

  Future<void> _uploadRelay(String sosId, int rssi) async {
    final now = DateTime.now();
    final previous = _lastRelayTimes[sosId];
    if (previous != null && now.difference(previous) < _maximumRelayInterval) {
      return;
    }

    try {
      final preferences = await SharedPreferences.getInstance();
      final lastRelayKey = 'ble_relay_last_$sosId';
      final lastRelayMillis = preferences.getInt(lastRelayKey);
      if (lastRelayMillis != null &&
          now.difference(DateTime.fromMillisecondsSinceEpoch(lastRelayMillis)) <
              _maximumRelayInterval) {
        return;
      }
      _lastRelayTimes[sosId] = now;
      await preferences.setInt(lastRelayKey, now.millisecondsSinceEpoch);

      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw StateError('Sign in before participating in community relay.');
      }

      final location = await LocationService().getCurrentLocation();
      final relay = FirebaseFirestore.instance.collection('ble_relays').doc();
      await relay.set({
        'helperUid': user.uid,
        'victimSosId': sosId,
        'lat': location.latitude,
        'lng': location.longitude,
        'rssi': rssi,
        'source': 'BLE_RELAYED',
        'createdAt': FieldValue.serverTimestamp(),
      });

      final count = preferences.getInt(_relayCountKey) ?? 0;
      await preferences.setInt(_relayCountKey, count + 1);
    } catch (error) {
      _lastRelayTimes.remove(sosId);
      debugPrint('Could not forward a nearby SOS beacon: $error');
    }
  }
}
