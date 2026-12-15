import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:women_safety_app/widgets/SafeHome/SafeHome.dart';
import 'package:women_safety_app/widgets/home_widgets/LiveSafe.dart';
import 'package:women_safety_app/widgets/home_widgets/custom_appbar.dart';
import 'package:women_safety_app/widgets/home_widgets/emergency.dart';
import 'package:women_safety_app/screens/sos_countdown_screen.dart';
import 'package:women_safety_app/services/safety_settings_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int qIndex = 0;
  StreamSubscription<AccelerometerEvent>? _shakeSubscription;
  final List<DateTime> _shakeTimes = [];
  DateTime? _lastShakeEvent;
  bool _sosRouteOpen = false;

  void getRandomQuote() {
    setState(() {
      qIndex = Random().nextInt(7);
    });
  }

  @override
  void initState() {
    super.initState();
    SafetySettingsService.shakeToSosEnabled.addListener(_onShakeSettingChanged);
    getRandomQuote();
    _configureShakeListener();
  }

  void _onShakeSettingChanged() {
    unawaited(_configureShakeListener());
  }

  @override
  void dispose() {
    SafetySettingsService.shakeToSosEnabled.removeListener(
      _onShakeSettingChanged,
    );
    _shakeSubscription?.cancel();
    super.dispose();
  }

  Future<void> _configureShakeListener() async {
    bool enabled;
    try {
      enabled = await SafetySettingsService().isShakeToSosEnabled();
    } catch (error) {
      debugPrint('Could not load Shake-to-SOS preference: $error');
      return;
    }
    if (!mounted) {
      return;
    }
    if (!enabled) {
      await _shakeSubscription?.cancel();
      _shakeSubscription = null;
      _shakeTimes.clear();
      return;
    }
    if (_shakeSubscription != null) {
      return;
    }

    try {
      _shakeSubscription =
          accelerometerEventStream(
            samplingPeriod: SensorInterval.gameInterval,
          ).listen(
            _handleAcceleration,
            onError: (Object error) {
              debugPrint('Shake-to-SOS sensor stream failed: $error');
            },
          );
    } catch (error) {
      debugPrint('Could not start Shake-to-SOS sensor stream: $error');
    }
  }

  void _handleAcceleration(AccelerometerEvent event) {
    final magnitude = sqrt(
      event.x * event.x + event.y * event.y + event.z * event.z,
    );
    if (magnitude < 22) {
      return;
    }

    final now = DateTime.now();
    if (_lastShakeEvent != null &&
        now.difference(_lastShakeEvent!) < const Duration(milliseconds: 250)) {
      return;
    }
    _lastShakeEvent = now;
    _shakeTimes.removeWhere(
      (time) => now.difference(time) > const Duration(seconds: 2),
    );
    _shakeTimes.add(now);
    if (_shakeTimes.length >= 3) {
      _shakeTimes.clear();
      unawaited(_openSos());
    }
  }

  Future<void> _openSos({bool testMode = false}) async {
    if (!mounted || _sosRouteOpen) {
      return;
    }
    _sosRouteOpen = true;
    try {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => SosCountdownScreen(testMode: testMode),
        ),
      );
    } finally {
      _sosRouteOpen = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Column(
            children: [
              CustomAppbar(quoteIndex: qIndex, onTap: getRandomQuote),
              Expanded(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Text(
                        "EMERGENCY",
                        style: TextStyle(
                          fontSize: 35,
                          fontWeight: FontWeight.w100,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          FilledButton.icon(
                            onPressed: _openSos,
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.red.shade800,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 18),
                            ),
                            icon: const Icon(Icons.sos),
                            label: const Text(
                              'SOS - Send emergency alert',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          OutlinedButton.icon(
                            onPressed: () => _openSos(testMode: true),
                            icon: const Icon(Icons.science_outlined),
                            label: const Text('Safe Test Mode'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Emergency(),
                    Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Text(
                        "Explore LiveSafe",
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w100,
                        ),
                      ),
                    ),
                    LiveSafe(),
                    SafeHome(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
