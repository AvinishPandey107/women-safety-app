import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:women_safety_app/model/trusted_contact.dart';
import 'package:women_safety_app/services/safety_settings_service.dart';
import 'package:women_safety_app/services/trusted_contacts_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test(
    'trusted contacts can be added, updated, and removed by phone',
    () async {
      final service = TrustedContactsService();
      await service.save(
        const TrustedContact(name: 'Alex', phone: '+1 555-1234'),
      );
      await service.save(
        const TrustedContact(name: 'Alex Work', phone: '+1 (555) 1234'),
      );

      final savedContacts = await service.getAll();
      expect(savedContacts, hasLength(1));
      expect(savedContacts.single.name, 'Alex Work');
      expect(savedContacts.single.phone, '+1 (555) 1234');

      await service.remove(
        const TrustedContact(name: 'Alex', phone: '+15551234'),
      );
      expect(await service.getAll(), isEmpty);
    },
  );

  test(
    'trusted contacts reject missing names and invalid phone numbers',
    () async {
      final service = TrustedContactsService();
      await expectLater(
        service.save(const TrustedContact(name: ' ', phone: '12345')),
        throwsFormatException,
      );
      await expectLater(
        service.save(const TrustedContact(name: 'Alex', phone: 'abc')),
        throwsFormatException,
      );
      await expectLater(
        service.save(const TrustedContact(name: 'Alex', phone: '-----')),
        throwsFormatException,
      );
    },
  );

  test('SOS PIN defaults to 1234 and only accepts four digits', () async {
    final settings = SafetySettingsService();
    expect(await settings.getSosPin(), '1234');

    await settings.setSosPin('5678');
    expect(await settings.getSosPin(), '5678');
    await expectLater(settings.setSosPin('123'), throwsFormatException);
  });
}
