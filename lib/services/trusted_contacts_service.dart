import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:women_safety_app/model/trusted_contact.dart';

class TrustedContactsService {
  static const _storageKey = 'trusted_emergency_contacts';

  Future<List<TrustedContact>> getAll() async {
    final preferences = await SharedPreferences.getInstance();
    final saved = preferences.getString(_storageKey);
    if (saved == null || saved.isEmpty) {
      return const [];
    }

    final decoded = jsonDecode(saved);
    if (decoded is! List) {
      throw const FormatException('Saved trusted contacts are invalid.');
    }

    return decoded.map(TrustedContact.fromJson).toList(growable: false);
  }

  Future<void> save(TrustedContact contact) async {
    final name = contact.name.trim();
    final phone = contact.phone.trim();
    if (name.isEmpty || !TrustedContact.isValidPhone(phone)) {
      throw const FormatException(
        'Enter a contact name and valid phone number.',
      );
    }

    final contacts = (await getAll()).toList();
    final normalizedPhone = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    final existingIndex = contacts.indexWhere(
      (saved) => saved.normalizedPhone == normalizedPhone,
    );
    final normalizedContact = TrustedContact(name: name, phone: phone);
    if (existingIndex < 0) {
      contacts.add(normalizedContact);
    } else {
      contacts[existingIndex] = normalizedContact;
    }
    await _write(contacts);
  }

  Future<void> remove(TrustedContact contact) async {
    final contacts = (await getAll()).toList();
    contacts.removeWhere(
      (saved) => saved.normalizedPhone == contact.normalizedPhone,
    );
    await _write(contacts);
  }

  Future<void> _write(List<TrustedContact> contacts) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _storageKey,
      jsonEncode(contacts.map((contact) => contact.toJson()).toList()),
    );
  }
}
