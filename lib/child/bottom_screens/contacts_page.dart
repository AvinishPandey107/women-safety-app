import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:women_safety_app/model/trusted_contact.dart';
import 'package:women_safety_app/services/trusted_contacts_service.dart';
import 'package:women_safety_app/utils/contants.dart';

class ContactsPage extends StatefulWidget {
  const ContactsPage({super.key});

  @override
  State<ContactsPage> createState() => _ContactsPageState();
}

class _ContactsPageState extends State<ContactsPage> {
  final _trustedContactsService = TrustedContactsService();
  List<Contact> contacts = [];
  List<TrustedContact> _trustedContacts = const [];
  bool _loadingTrustedContacts = true;

  @override
  void initState() {
    super.initState();
    _loadTrustedContacts();
    askPermissions();
  }

  Future<void> _loadTrustedContacts() async {
    try {
      final savedContacts = await _trustedContactsService.getAll();
      if (mounted) {
        setState(() {
          _trustedContacts = savedContacts;
          _loadingTrustedContacts = false;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _loadingTrustedContacts = false;
        });
        _showMessage('Could not load trusted contacts: $error');
      }
    }
  }

  Future<void> askPermissions() async {
    try {
      final permissionStatus = await getContactsPermission();
      if (permissionStatus == PermissionStatus.granted) {
        await getAllContacts();
      } else if (mounted) {
        handleInvalidPermissions(permissionStatus);
      }
    } catch (error) {
      if (mounted) {
        _showMessage('Could not access device contacts: $error');
      }
    }
  }

  void handleInvalidPermissions(PermissionStatus permissionstatus) {
    if (permissionstatus == PermissionStatus.denied) {
      dialogueBox(context, "Access to the contacts denied by the user");
    } else if (permissionstatus == PermissionStatus.permanentlyDenied) {
      dialogueBox(context, "May contact does not exists in this device");
    }
  }

  Future<PermissionStatus> getContactsPermission() async {
    PermissionStatus permission = await Permission.contacts.status;
    if (permission != PermissionStatus.granted &&
        permission != PermissionStatus.permanentlyDenied) {
      PermissionStatus permissionStatus = await Permission.contacts.request();
      return permissionStatus;
    } else {
      return permission;
    }
  }

  Future<void> getAllContacts() async {
    final deviceContacts = await FlutterContacts.getContacts(
      withProperties: true,
    );
    if (mounted) {
      setState(() {
        contacts = deviceContacts;
      });
    }
  }

  Future<void> _addManually() async {
    final nameController = TextEditingController();
    final phoneController = TextEditingController();
    final result = await showDialog<TrustedContact>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Add trusted contact'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Name'),
            ),
            TextField(
              controller: phoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Phone number'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(
              TrustedContact(
                name: nameController.text,
                phone: phoneController.text,
              ),
            ),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    nameController.dispose();
    phoneController.dispose();

    if (result != null) {
      await _saveTrustedContact(result);
    }
  }

  Future<void> _addDeviceContact(Contact contact) async {
    if (contact.phones.isEmpty) {
      _showMessage('${contact.displayName} does not have a phone number.');
      return;
    }
    await _saveTrustedContact(
      TrustedContact(
        name: contact.displayName,
        phone: contact.phones.first.number,
      ),
    );
  }

  Future<void> _saveTrustedContact(TrustedContact contact) async {
    try {
      await _trustedContactsService.save(contact);
      await _loadTrustedContacts();
      if (mounted) {
        _showMessage('${contact.name} saved as a trusted contact.');
      }
    } on FormatException catch (error) {
      _showMessage(error.message);
    } catch (error) {
      _showMessage('Could not save trusted contact: $error');
    }
  }

  Future<void> _removeTrustedContact(TrustedContact contact) async {
    try {
      await _trustedContactsService.remove(contact);
      await _loadTrustedContacts();
    } catch (error) {
      _showMessage('Could not remove trusted contact: $error');
    }
  }

  void _showMessage(String message) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Trusted Contacts'),
        actions: [
          IconButton(
            onPressed: _addManually,
            icon: const Icon(Icons.person_add_alt_1),
            tooltip: 'Add trusted contact manually',
          ),
        ],
      ),
      body: ListView(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text(
              'Trusted emergency contacts',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          if (_loadingTrustedContacts)
            const Center(child: CircularProgressIndicator())
          else if (_trustedContacts.isEmpty)
            const ListTile(
              title: Text('No trusted contacts saved yet.'),
              subtitle: Text('Add contacts before testing SMS alerts.'),
            )
          else
            ..._trustedContacts.map(
              (contact) => ListTile(
                leading: const Icon(Icons.shield_outlined),
                title: Text(contact.name),
                subtitle: Text(contact.phone),
                trailing: IconButton(
                  onPressed: () => _removeTrustedContact(contact),
                  icon: const Icon(Icons.delete_outline),
                  tooltip: 'Remove ${contact.name}',
                ),
              ),
            ),
          const Divider(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Phone contacts',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                TextButton.icon(
                  onPressed: askPermissions,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Reload'),
                ),
              ],
            ),
          ),
          if (contacts.isEmpty)
            const ListTile(
              title: Text('No device contacts loaded.'),
              subtitle: Text(
                'Grant contacts permission to choose from your phone.',
              ),
            )
          else
            ...contacts.map(
              (contact) => ListTile(
                title: Text(contact.displayName),
                subtitle: contact.phones.isEmpty
                    ? const Text('No phone number')
                    : Text(contact.phones.first.number),
                trailing: const Icon(Icons.add_circle_outline),
                onTap: () => _addDeviceContact(contact),
              ),
            ),
        ],
      ),
    );
  }
}
