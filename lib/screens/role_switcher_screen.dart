import 'package:material_ui/material_ui.dart';
import 'package:women_safety_app/child/bottom_page.dart';
import 'package:women_safety_app/screens/guardian_dashboard.dart';
import 'package:women_safety_app/screens/safety_settings_screen.dart';

class RoleSwitcherScreen extends StatelessWidget {
  const RoleSwitcherScreen({super.key});

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Choose a view')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.shield_outlined),
              title: const Text('User safety home'),
              subtitle: const Text('SOS, Safe Test Mode, and nearby places'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _open(context, const BottomPage()),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.people_outline),
              title: const Text('Guardian Dashboard'),
              subtitle: const Text(
                'View active alerts addressed to this signed-in account.',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _open(context, const GuardianDashboard()),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.settings_outlined),
              title: const Text('Safety Settings'),
              subtitle: const Text('PIN, Shake-to-SOS, and BLE opt-ins'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _open(context, const SafetySettingsScreen()),
            ),
          ),
        ],
      ),
    );
  }
}
