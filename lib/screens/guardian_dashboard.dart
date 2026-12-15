import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

class GuardianDashboard extends StatefulWidget {
  const GuardianDashboard({super.key});

  @override
  State<GuardianDashboard> createState() => _GuardianDashboardState();
}

class _GuardianDashboardState extends State<GuardianDashboard> {
  final _firestore = FirebaseFirestore.instance;
  Stream<QuerySnapshot<Map<String, dynamic>>>? _alertsStream;
  String? _accountError;
  final Set<String> _acknowledging = {};

  @override
  void initState() {
    super.initState();
    final user = FirebaseAuth.instance.currentUser;
    final email = user?.email?.trim().toLowerCase();
    if (user == null || email == null || email.isEmpty) {
      _accountError = 'Sign in with a guardian account to view alerts.';
      return;
    }

    _alertsStream = _firestore
        .collection('sos_alerts')
        .where('guardianEmail', isEqualTo: email)
        .snapshots();
  }

  Widget _buildRelayLocation(String sosId) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _firestore
          .collection('ble_relays')
          .where('victimSosId', isEqualTo: sosId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Text('BLE relay status unavailable: ${snapshot.error}');
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const SizedBox.shrink();
        }

        final relays = snapshot.data!.docs.toList()
          ..sort((left, right) {
            final leftTime = left.data()['createdAt'];
            final rightTime = right.data()['createdAt'];
            if (leftTime is! Timestamp || rightTime is! Timestamp) {
              return 0;
            }
            return rightTime.compareTo(leftTime);
          });
        final relay = relays.first.data();
        final lat = relay['lat'];
        final lng = relay['lng'];
        if (lat is! num || lng is! num) {
          return const Text('A community relay reported an invalid location.');
        }
        return Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            'Latest BLE relay: ${lat.toStringAsFixed(5)}, '
            '${lng.toStringAsFixed(5)} (RSSI ${relay['rssi'] ?? 'unknown'})',
          ),
        );
      },
    );
  }

  Future<void> _acknowledge(
    DocumentReference<Map<String, dynamic>> reference,
  ) async {
    if (_acknowledging.contains(reference.id)) {
      return;
    }
    setState(() {
      _acknowledging.add(reference.id);
    });

    try {
      await reference.update({
        'acknowledgedByGuardian': true,
        'acknowledgedAt': FieldValue.serverTimestamp(),
      });
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not acknowledge this alert: $error')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _acknowledging.remove(reference.id);
        });
      }
    }
  }

  Future<void> _openMap(Map<String, dynamic> data) async {
    final lat = data['lat'];
    final lng = data['lng'];
    if (lat is! num || lng is! num) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This alert has no GPS coordinates.')),
      );
      return;
    }

    final uri = Uri.https('www.google.com', '/maps/search/', {
      'api': '1',
      'query': '${lat.toDouble()},${lng.toDouble()}',
    });
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open Google Maps.')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open Google Maps: $error')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Guardian Dashboard')),
      body: _accountError != null
          ? Center(child: Text(_accountError!))
          : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _alertsStream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'Could not load guardian alerts: ${snapshot.error}',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final alerts =
                    snapshot.data!.docs
                        .where((doc) => doc.data()['status'] == 'ACTIVE')
                        .toList()
                      ..sort((a, b) {
                        final aTime = a.data()['createdAt'];
                        final bTime = b.data()['createdAt'];
                        if (aTime is! Timestamp || bTime is! Timestamp) {
                          return 0;
                        }
                        return bTime.compareTo(aTime);
                      });
                if (alerts.isEmpty) {
                  return const Center(
                    child: Text('No active alerts addressed to this account.'),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: alerts.length,
                  itemBuilder: (context, index) {
                    final document = alerts[index];
                    final data = document.data();
                    final acknowledged = data['acknowledgedByGuardian'] == true;
                    final battery = data['batteryPercent'];
                    final speed = data['speedKmh'];
                    final motion = data['motionState'] is String
                        ? data['motionState'] as String
                        : 'Unknown';
                    final lat = data['lat'];
                    final lng = data['lng'];

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.warning_amber_rounded,
                                  color: Colors.red,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    data['ownerName'] is String
                                        ? data['ownerName'] as String
                                        : 'SOS alert',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleLarge,
                                  ),
                                ),
                                if (data['testMode'] == true)
                                  const Chip(label: Text('TEST')),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              lat is num && lng is num
                                  ? 'Coordinates: ${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}'
                                  : 'Coordinates: unavailable',
                            ),
                            Text(
                              'Battery: ${battery is num ? '$battery%' : 'unknown'}',
                            ),
                            Text(
                              'Motion: $motion'
                              '${speed is num ? ' - ${speed.toStringAsFixed(1)} km/h' : ''}',
                            ),
                            _buildRelayLocation(document.id),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () => _openMap(data),
                                    icon: const Icon(Icons.map_outlined),
                                    label: const Text('Open in Maps'),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: FilledButton(
                                    onPressed:
                                        acknowledged ||
                                            _acknowledging.contains(document.id)
                                        ? null
                                        : () =>
                                              _acknowledge(document.reference),
                                    child: Text(
                                      acknowledged
                                          ? 'On my way'
                                          : "I'm On My Way",
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
    );
  }
}
