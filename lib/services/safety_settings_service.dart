import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SafetySettingsService {
  static final ValueNotifier<bool> shakeToSosEnabled = ValueNotifier(false);
  static const _shakeToSosKey = 'shake_to_sos_enabled';
  static const _bleBeaconKey = 'ble_sos_beacon_enabled';
  static const _communityRelayKey = 'community_ble_relay_enabled';
  static const _sosPinKey = 'sos_end_pin';

  Future<bool> isShakeToSosEnabled() async {
    final preferences = await SharedPreferences.getInstance();
    final enabled = preferences.getBool(_shakeToSosKey) ?? false;
    shakeToSosEnabled.value = enabled;
    return enabled;
  }

  Future<void> setShakeToSosEnabled(bool enabled) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(_shakeToSosKey, enabled);
    shakeToSosEnabled.value = enabled;
  }

  Future<bool> isBleBeaconEnabled() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getBool(_bleBeaconKey) ?? false;
  }

  Future<void> setBleBeaconEnabled(bool enabled) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(_bleBeaconKey, enabled);
  }

  Future<bool> isCommunityRelayEnabled() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getBool(_communityRelayKey) ?? false;
  }

  Future<void> setCommunityRelayEnabled(bool enabled) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(_communityRelayKey, enabled);
  }

  Future<String> getSosPin() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getString(_sosPinKey) ?? '1234';
  }

  Future<void> setSosPin(String pin) async {
    if (!RegExp(r'^\d{4}$').hasMatch(pin)) {
      throw const FormatException('The SOS PIN must contain exactly 4 digits.');
    }

    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_sosPinKey, pin);
  }
}
