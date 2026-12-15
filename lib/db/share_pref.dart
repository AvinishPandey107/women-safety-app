import 'package:shared_preferences/shared_preferences.dart';

class MySharedPreference {
  static SharedPreferences? _preferences;
  static const String key = 'usertype';

  static init() async {
    _preferences = await SharedPreferences.getInstance();
    return _preferences;
  }

  static Future saveUserType(String type) async {
    return await _preferences!.setString(key, type);
  }

  static Future<String>? getUserType() async =>
      await _preferences!.getString(key) ?? "";

  static Future<void> saveGuardianEmail(String uid, String email) async {
    final normalizedEmail = email.trim().toLowerCase();
    await _preferences!.setString('sos_guardian_email_$uid', normalizedEmail);
  }
}
