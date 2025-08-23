import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:geolocator/geolocator.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:nfc_manager/nfc_manager.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:zerue_app/models/schedule.dart';
import 'package:zerue_app/models/order.dart';
import 'package:zerue_app/models/workday.dart';
import 'package:zerue_app/services/db.dart';
import 'package:zerue_app/utils/timecalc.dart';
import 'package:zerue_app/models/ruleset.dart';

class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key});

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  DateTime _currentDate = DateTime.now();
  final db = DatabaseService();
  final uid = FirebaseAuth.instance.currentUser!.uid;
  String? activeProjectId;

  @override
  void initState() {
    super.initState();
    _getActiveProjectId();
    _initNfc();
  }

  Future<void> _getActiveProjectId() async {
    var user = await db.getUser(uid);
    setState(() {
      activeProjectId = user?.activeProjectId;
    });
  }

  Future<void> _initNfc() async {
    bool isAvailable = await NfcManager.instance.isAvailable();
    if (isAvailable) {
      NfcManager.instance.startSession(
        pollingOptions: const {
          NfcPollingOption.iso14443,
          NfcPollingOption.iso15693,
        },
        onDiscovered: (NfcTag tag) async {
          _recordEvent('IN', 'NFC');
          NfcManager.instance.stopSession();
        },
      );
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('NFC not available on this device.')),
        );
      }
    }
  }

  Future<void> _recordEvent(String kind, String source) async {
    Position? position;
    if (source == 'GEO') {
      position = await Geolocator.getCurrentPosition();
    }

    String date = DateFormat('yyyy-MM-dd').format(_currentDate);
    String workdayId = '${uid}_${DateFormat('yyyyMMdd').format(_currentDate)}';

    Workday? workday = await db
        .streamWorkday(activeProjectId!, workdayId)
        .first;

    List<Event> events = workday?.events ?? [];
    events.add(Event(
      kind: kind,
      ts: Timestamp.now(),
      source: source,
      lat: position?.latitude,
      lng: position?.longitude,
    ));

    Schedule? schedule =
        await db.streamSchedule(activeProjectId!, date).first;
    String ruleSetKey = schedule?.type ?? 'plato';
    
    // For a real app, you would fetch the actual ruleset.
    var dummyRuleset = RuleSet(key: ruleSetKey, name: 'Plato 9h', baseHours: 9, mealBreakRequiredMinutes: 30, roundingMinutes: 5, overtimeTiers: [OvertimeTier(gtHours: 9, label: 'extra1'), OvertimeTier(gtHours: 10, label: 'extra2')]);
    Totals totals = computeTotals(events, dummyRuleset);

    Workday newWorkday = Workday(
      id: workdayId,
      uid: uid,
      date: date,
      ruleSetKey: ruleSetKey,
      events: events,
      totals: totals,
      adjustments: [],
    );

    await db.setWorkday(activeProjectId!, newWorkday);
  }

  @override
  Widget build(BuildContext context) {
    String date = DateFormat('yyyy-MM-dd').format(_currentDate);
    String workdayId = '${uid}_${DateFormat('yyyyMMdd').format(_currentDate)}';

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            IconButton(
              icon: const Icon(Icons.chevron_left),
              onPressed: () {
                setState(() {
                  _currentDate = _currentDate.subtract(const Duration(days: 1));
                });
              },
            ),
            Text(DateFormat('EEE, MMM d').format(_currentDate)),
            IconButton(
              icon: const Icon(Icons.chevron_right),
              onPressed: () {
                setState(() {
                  _currentDate = _currentDate.add(const Duration(days: 1));
                });
              },
            ),
          ],
        ),
      ),
      body: activeProjectId == null
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Clock-in controls
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      ElevatedButton(
                        onPressed: () => _recordEvent('IN', 'GEO'),
                        child: const Text('Entrar'),
                      ),
                      ElevatedButton(
                        onPressed: () => _recordEvent('MEAL_START', 'GEO'),
                        child: const Text('Pausa'),
                      ),
                      ElevatedButton(
                        onPressed: () => _recordEvent('MEAL_END', 'GEO'),
                        child: const Text('Reanudar'),
                      ),
                      ElevatedButton(
                        onPressed: () => _recordEvent('OUT', 'GEO'),
                        child: const Text('Salir'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  // Clock-in methods
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ActionChip(
                        label: const Text('NFC'),
                        onPressed: () {
                          // Already listening
                        },
                      ),
                      const SizedBox(width: 10),
                      ActionChip(
                        label: const Text('QR'),
                        onPressed: () {
                          Navigator.of(context).push(MaterialPageRoute(
                            builder: (context) => Scaffold(
                              appBar: AppBar(title: const Text('Scan QR Code')),
                              body: MobileScanner(
                                onDetect: (capture) {
                                  _recordEvent('IN', 'QR');
                                  Navigator.of(context).pop();
                                },
                              ),
                            ),
                          ));
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  // Day status
                  StreamBuilder<Workday?>(
                    stream: db.streamWorkday(activeProjectId!, workdayId),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData || snapshot.data == null) {
                        return const Text('No data for this day.');
                      }
                      Workday workday = snapshot.data!;
                      Event? inEvent = workday.events.cast<Event?>().firstWhere((e) => e?.kind == 'IN', orElse: () => null);
                      Event? outEvent = workday.events.cast<Event?>().lastWhere((e) => e?.kind == 'OUT', orElse: () => null);

                      return Column(
                        children: [
                          Text('Inicio: ${inEvent != null ? DateFormat.Hm().format(inEvent.ts.toDate()) : 'N/A'}'),
                          Text('Fin: ${outEvent != null ? DateFormat.Hm().format(outEvent.ts.toDate()) : 'N/A'}'),
                          Text('Trabajado: ${workday.totals.workedMin} min'),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 20),
                  // Order info
                  StreamBuilder<ShootOrder?>(
                    stream: db.streamOrder(activeProjectId!, date),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData || snapshot.data == null) {
                        return const Text('No order for this day.');
                      }
                      ShootOrder order = snapshot.data!;
                      return Column(
                        children: [
                          Text('Llamado: ${order.parsed?.callTimesByUser[uid] ?? 'N/A'}'),
                          ElevatedButton(
                            onPressed: () {},
                            child: const Text('Abrir PDF'),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
    );
  }
}
