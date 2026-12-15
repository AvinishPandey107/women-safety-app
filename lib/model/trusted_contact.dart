class TrustedContact {
  const TrustedContact({required this.name, required this.phone});

  final String name;
  final String phone;

  String get normalizedPhone => phone.replaceAll(RegExp(r'[^0-9+]'), '');

  static bool isValidPhone(String phone) {
    return RegExp(r'^\+?[0-9 ()-]{5,20}$').hasMatch(phone) &&
        phone.replaceAll(RegExp(r'\D'), '').length >= 5;
  }

  Map<String, String> toJson() => {'name': name, 'phone': phone};

  static TrustedContact fromJson(Object? value) {
    if (value is! Map<String, dynamic> ||
        value['name'] is! String ||
        value['phone'] is! String) {
      throw const FormatException('Invalid trusted contact data.');
    }

    final name = (value['name'] as String).trim();
    final phone = (value['phone'] as String).trim();
    if (name.isEmpty || !isValidPhone(phone)) {
      throw const FormatException('Trusted contacts need a name and number.');
    }
    return TrustedContact(name: name, phone: phone);
  }
}
