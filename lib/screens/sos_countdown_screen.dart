import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:vibration/vibration.dart';
import 'package:women_safety_app/services/sos_service.dart';

class SosCountdownScreen extends StatefulWidget {
  const SosCountdownScreen({super.key, this.testMode = false});

  final bool testMode;

  @override
  State<SosCountdownScreen> createState() => _SosCountdownScreenState();
}

class _SosCountdownScreenState extends State<SosCountdownScreen> {
  final _sosService = SosService();
  Timer? _countdown;
  StreamSubscription<bool>? _acknowledgementSubscription;
  int _secondsRemaining = 7;
  bool _isDispatching = false;
  bool _dispatchFailed = false;
  bool _isActive = false;
  bool _guardianAcknowledged = false;
  bool _alertSaved = false;
  String? _sosId;
  String _smsStatus = '';
  List<String> _warnings = const [];

  @override
  void initState() {
    super.initState();
    _countdown = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsRemaining <= 1) {
        timer.cancel();
        setState(() {
          _secondsRemaining = 0;
          _isDispatching = true;
        });
        unawaited(_dispatch());
      } else {
        setState(() {
          _secondsRemaining--;
        });
      }
    });
  }

  @override
  void dispose() {
    _countdown?.cancel();
    _acknowledgementSubscription?.cancel();
    super.dispose();
  }

  void _cancelCountdown() {
    _countdown?.cancel();
    Navigator.of(context).pop();
  }

  Future<void> _dispatch() async {
    try {
      final result = await _sosService.startSos(testMode: widget.testMode);
      if (!mounted) {
        return;
      }
      setState(() {
        _isDispatching = false;
        _isActive = true;
        _sosId = result.sosId;
        _alertSaved = result.alertSaved;
        _smsStatus = result.smsStatus;
        _warnings = result.warnings;
      });
      if (result.alertSaved) {
        _listenForAcknowledgement(result.sosId);
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _isDispatching = false;
          _dispatchFailed = true;
          _warnings = ['SOS dispatch did not complete: $error'];
        });
      }
    }
  }

  void _listenForAcknowledgement(String sosId) {
    _acknowledgementSubscription = _sosService
        .watchGuardianAcknowledgement(sosId)
        .listen(
          (acknowledged) {
            if (!mounted || !acknowledged || _guardianAcknowledged) {
              return;
            }
            setState(() {
              _guardianAcknowledged = true;
            });
            unawaited(_vibrateForAcknowledgement());
          },
          onError: (Object error) {
            if (mounted) {
              setState(() {
                _warnings = [
                  ..._warnings,
                  'Acknowledgment listener failed: $error',
                ];
              });
            }
          },
        );
  }

  Future<void> _vibrateForAcknowledgement() async {
    try {
      if (await Vibration.hasVibrator()) {
        await Vibration.vibrate(duration: 100);
        await Future<void>.delayed(const Duration(milliseconds: 180));
        await Vibration.vibrate(duration: 100);
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _warnings = [..._warnings, 'Confirmation vibration failed: $error'];
        });
      }
    }
  }

  Future<void> _endSos() async {
    final controller = TextEditingController();
    final enteredPin = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('End active SOS'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          maxLength: 4,
          obscureText: true,
          decoration: const InputDecoration(
            labelText: 'Enter your 4-digit PIN',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Keep SOS active'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
            child: const Text('End SOS'),
          ),
        ],
      ),
    );
    controller.dispose();

    if (enteredPin == null || !mounted) {
      return;
    }
    final bool pinIsValid;
    try {
      pinIsValid = await _sosService.verifyPin(enteredPin.trim());
    } catch (error) {
      _showMessage('Could not verify the SOS PIN: $error');
      return;
    }
    if (!pinIsValid) {
      if (mounted) {
        _showMessage('Incorrect PIN. The SOS remains active.');
      }
      return;
    }

    final id = _sosId;
    if (id == null) {
      _showMessage('No active SOS ID is available to close.');
      return;
    }

    final result = await _sosService.endSos(id);
    if (!mounted) {
      return;
    }
    if (result.warnings.isNotEmpty) {
      setState(() {
        _warnings = [..._warnings, ...result.warnings];
      });
    }
    Navigator.of(context).pop();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.testMode ? 'Safe Test Mode' : 'Emergency SOS';
    return PopScope(
      canPop: !_isActive,
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: !_isActive,
          title: Text(title),
        ),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (widget.testMode)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(12),
                        child: Text('[TEST ALERT - NO EMERGENCY]'),
                      ),
                    ),
                  const SizedBox(height: 16),
                  if (_dispatchFailed) ...[
                    const Icon(
                      Icons.error_outline,
                      size: 72,
                      color: Colors.red,
                    ),
                    const SizedBox(height: 12),
                    const Text('SOS dispatch failed.'),
                    const SizedBox(height: 12),
                    ..._warnings.map(
                      (warning) => Text(
                        warning,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Close'),
                    ),
                  ] else if (!_isActive && !_isDispatching) ...[
                    const Icon(
                      Icons.warning_amber_rounded,
                      size: 72,
                      color: Colors.deepOrange,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Sending in $_secondsRemaining seconds',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'The alert will include your available location and '
                      'send an SMS to your saved trusted contacts. Cancel now '
                      'if this was accidental.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    OutlinedButton.icon(
                      onPressed: _cancelCountdown,
                      icon: const Icon(Icons.close),
                      label: const Text('Cancel alert'),
                    ),
                  ] else if (_isDispatching) ...[
                    const CircularProgressIndicator(),
                    const SizedBox(height: 16),
                    const Text('Dispatching your alert...'),
                  ] else ...[
                    const Icon(
                      Icons.shield_outlined,
                      size: 72,
                      color: Colors.red,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      widget.testMode ? 'Test alert active' : 'SOS is active',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    Text(_smsStatus, textAlign: TextAlign.center),
                    const SizedBox(height: 8),
                    Text(
                      _alertSaved ? 'Guardian alert is active.' : 'Guardian alert is not available; see details below.',
                      textAlign: TextAlign.center,
                    ),
                    if (_guardianAcknowledged) ...[
                      const SizedBox(height: 16),
                      const Text(
                        'Your guardian acknowledged the alert.',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                    if (_warnings.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      ..._warnings.map(
                        (warning) => Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Text(
                            warning,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      onPressed: _endSos,
                      icon: const Icon(Icons.lock_open),
                      label: const Text('End SOS with PIN'),
                    ),
                    if (_sosId != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        'SOS reference: $_sosId',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
