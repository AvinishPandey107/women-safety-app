import 'package:material_ui/material_ui.dart';
import 'package:women_safety_app/services/ble_sos_relay_service.dart';
import 'package:women_safety_app/services/safety_settings_service.dart';

class SafetySettingsScreen extends StatefulWidget {
  const SafetySettingsScreen({super.key});

  @override
  State<SafetySettingsScreen> createState() => _SafetySettingsScreenState();
}

class _SafetySettingsScreenState extends State<SafetySettingsScreen> {
  final _settings = SafetySettingsService();
  final _relay = BleSosRelayService();
  final _pinController = TextEditingController();

  bool _loading = true;
  bool _shakeEnabled = false;
  bool _beaconEnabled = false;
  bool _relayEnabled = false;
  bool _busy = false;
  int _relayCount = 0;
  String? _message;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _loadSettings() async {
    try {
      final shakeEnabled = await _settings.isShakeToSosEnabled();
      final beaconEnabled = await _settings.isBleBeaconEnabled();
      final relayEnabled = await _settings.isCommunityRelayEnabled();
      final pin = await _settings.getSosPin();
      final relayCount = await _relay.getRelayCount();
      if (!mounted) {
        return;
      }

      setState(() {
        _shakeEnabled = shakeEnabled;
        _beaconEnabled = beaconEnabled;
        _relayEnabled = relayEnabled;
        _pinController.text = pin;
        _relayCount = relayCount;
        _loading = false;
      });

      if (relayEnabled) {
        try {
          await _relay.startCommunityRelay();
          if (!mounted) {
            await _relay.stopCommunityRelay();
            return;
          }
        } catch (error) {
          await _settings.setCommunityRelayEnabled(false);
          if (mounted) {
            setState(() {
              _relayEnabled = false;
              _message = 'Could not start Community BLE Relay: $error';
            });
          }
        }
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _loading = false;
          _message = 'Could not load or start safety settings: $error';
          _relayEnabled = false;
        });
      }
    }
  }

  Future<void> _setShake(bool enabled) async {
    try {
      await _settings.setShakeToSosEnabled(enabled);
      if (mounted) {
        setState(() {
          _shakeEnabled = enabled;
          _message = null;
        });
      }
    } catch (error) {
      _showMessage('Could not save Shake-to-SOS setting: $error');
    }
  }

  Future<void> _setBeacon(bool enabled) async {
    try {
      await _settings.setBleBeaconEnabled(enabled);
      if (mounted) {
        setState(() {
          _beaconEnabled = enabled;
          _message = enabled
              ? 'Your SOS ID will be broadcast only during an offline SOS.'
              : 'SOS Bluetooth beacon is disabled.';
        });
      }
    } catch (error) {
      _showMessage('Could not save Bluetooth beacon setting: $error');
    }
  }

  Future<void> _setRelay(bool enabled) async {
    if (_busy) {
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
    });

    if (enabled) {
      try {
        await _relay.startCommunityRelay();
        await _settings.setCommunityRelayEnabled(true);
        final count = await _relay.getRelayCount();
        if (!mounted) {
          await _relay.stopCommunityRelay();
          return;
        }
        setState(() {
          _relayEnabled = true;
          _relayCount = count;
          _busy = false;
          _message = 'Community relay is enabled while this screen is open.';
        });
      } catch (error) {
        await _settings.setCommunityRelayEnabled(false);
        if (mounted) {
          setState(() {
            _relayEnabled = false;
            _busy = false;
            _message = 'Could not enable Community BLE Relay: $error';
          });
        }
      }
      return;
    }

    try {
      await _relay.stopCommunityRelay();
      await _settings.setCommunityRelayEnabled(false);
      if (mounted) {
        setState(() {
          _relayEnabled = false;
          _busy = false;
          _message = 'Community relay is stopped.';
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _busy = false;
          _message = 'Could not stop Community BLE Relay: $error';
        });
      }
    }
  }

  Future<void> _savePin() async {
    try {
      await _settings.setSosPin(_pinController.text.trim());
      _showMessage('SOS ending PIN saved on this device.');
    } on FormatException catch (error) {
      _showMessage(error.message);
    } catch (error) {
      _showMessage('Could not save the SOS PIN: $error');
    }
  }

  void _showMessage(String message) {
    if (!mounted) {
      return;
    }
    setState(() {
      _message = message;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Safety Settings')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Safety Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Shake-to-SOS'),
            subtitle: const Text(
              'Opt in to a strong three-shake trigger while Home is open.',
            ),
            value: _shakeEnabled,
            onChanged: _setShake,
          ),
          const Divider(),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Share SOS by Bluetooth when offline'),
            subtitle: const Text(
              'Advertise your short SOS ID only while an SOS is active.',
            ),
            value: _beaconEnabled,
            onChanged: _setBeacon,
          ),
          const Divider(),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Community BLE Relay'),
            subtitle: const Text(
              'Scan for this app’s SOS beacons and share this phone’s location '
              'with the alert’s authorized guardian while the app is running. '
              'Disable this switch to stop scanning.',
            ),
            value: _relayEnabled,
            onChanged: _busy ? null : _setRelay,
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.bluetooth_searching),
            title: const Text('Relayed Beacons Count'),
            trailing: Text('$_relayCount'),
          ),
          const Divider(),
          TextField(
            controller: _pinController,
            keyboardType: TextInputType.number,
            maxLength: 4,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: '4-digit SOS ending PIN',
              helperText: 'Default PIN: 1234',
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton(
              onPressed: _savePin,
              child: const Text('Save PIN'),
            ),
          ),
          if (_busy) ...[
            const SizedBox(height: 12),
            const Center(child: CircularProgressIndicator()),
          ],
          if (_message != null) ...[
            const SizedBox(height: 12),
            Text(_message!, style: Theme.of(context).textTheme.bodyMedium),
          ],
          const SizedBox(height: 12),
          const Text(
            'Bluetooth scanning and SOS beacon sharing are optional. '
            'Android may ask for Bluetooth and location permission when enabled. '
            'Disable a switch at any time to stop the corresponding feature.',
          ),
        ],
      ),
    );
  }
}
