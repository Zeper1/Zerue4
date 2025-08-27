import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:geolocator/geolocator.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:nfc_manager/nfc_manager.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import 'package:zerue_app/models/user.dart';
import 'package:zerue_app/models/schedule.dart';
import 'package:zerue_app/models/order.dart';
import 'package:zerue_app/models/workday.dart';
import 'package:zerue_app/models/ruleset.dart';
import 'package:zerue_app/services/db.dart';
import 'package:zerue_app/utils/timecalc.dart';
import 'package:zerue_app/providers/date_provider.dart';

class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key});

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  final db = DatabaseService();
  final uid = FirebaseAuth.instance.currentUser!.uid;

  Future<AppUser?> _getUser() async {
    return db.getUser(uid);
  }

  Future<void> _initNfc(String projectId, DateTime date) async {
    bool isAvailable = await NfcManager.instance.isAvailable();
    if (isAvailable && mounted) {
      NfcManager.instance.startSession(onDiscovered: (NfcTag tag) async {
        _recordEvent('IN', 'NFC', projectId, date);
        NfcManager.instance.stopSession();
      });
    }
  }

  Future<void> _recordEvent(String kind, String source, String projectId, DateTime date) async {
    Position? position;
    if (source == 'GEO') {
      position = await Geolocator.getCurrentPosition();
    }

    String dateStr = DateFormat('yyyy-MM-dd').format(date);
    String workdayId = '${uid}_${DateFormat('yyyyMMdd').format(date)}';

    Workday? workday = await db.streamWorkday(projectId, workdayId).first;
    List<Event> events = workday?.events ?? [];
    events.add(Event(
      kind: kind,
      ts: Timestamp.now(),
      source: source,
      lat: position?.latitude,
      lng: position?.longitude,
    ));

    Schedule? schedule = await db.streamSchedule(projectId, dateStr).first;
    String ruleSetKey = schedule?.type ?? 'plato';

    // In a real app, you would fetch the actual ruleset from db.
    var dummyRuleset = RuleSet(
      key: ruleSetKey, name: 'Plato 9h', baseHours: 9, mealBreakRequiredMinutes: 30, roundingMinutes: 5,
      overtimeTiers: [OvertimeTier(gtHours: 9, label: 'extra1'), OvertimeTier(gtHours: 10, label: 'extra2')]
    );
    Totals totals = computeTotals(events, dummyRuleset);

    Workday newWorkday = Workday(
      id: workdayId, uid: uid, date: dateStr, ruleSetKey: ruleSetKey,
      events: events, totals: totals, adjustments: [],
    );

    await db.setWorkday(projectId, newWorkday);
  }

  @override
  Widget build(BuildContext context) {
    final dateProvider = Provider.of<DateProvider>(context);
    final selectedDate = dateProvider.selectedDate;

    return FutureBuilder<AppUser?>(
      future: _getUser(),
      builder: (context, userSnapshot) {
        if (userSnapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!userSnapshot.hasData || userSnapshot.data?.activeProjectId == null) {
          return const Center(child: Text('No se pudo cargar la información del usuario.'));
        }

        final projectId = userSnapshot.data!.activeProjectId!;
        _initNfc(projectId, selectedDate);

        return Scaffold(
          appBar: AppBar(
            title: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left),
                  onPressed: () => dateProvider.setSelectedDate(selectedDate.subtract(const Duration(days: 1))),
                ),
                Text(DateFormat('EEE, MMM d').format(selectedDate)),
                IconButton(
                  icon: const Icon(Icons.chevron_right),
                  onPressed: () => dateProvider.setSelectedDate(selectedDate.add(const Duration(days: 1))),
                ),
              ],
            ),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Clock-in controls, Day status, Order info, etc.
                // This part can be built out using StreamBuilders for real-time data
                Text('Datos para el día: ${DateFormat('yyyy-MM-dd').format(selectedDate)}'),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    ElevatedButton(onPressed: () => _recordEvent('IN', 'GEO', projectId, selectedDate), child: const Text('Entrar')),
                    ElevatedButton(onPressed: () => _recordEvent('MEAL_START', 'GEO', projectId, selectedDate), child: const Text('Pausa')),
                    ElevatedButton(onPressed: () => _recordEvent('MEAL_END', 'GEO', projectId, selectedDate), child: const Text('Reanudar')),
                    ElevatedButton(onPressed: () => _recordEvent('OUT', 'GEO', projectId, selectedDate), child: const Text('Salir')),
                  ],
                ),
                 const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ActionChip(
                        label: const Text('NFC'),
                        onPressed: () { /* Already listening */ },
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
                                  _recordEvent('IN', 'QR', projectId, selectedDate);
                                  Navigator.of(context).pop();
                                },
                              ),
                            ),
                          ));
                        },
                      ),
                    ],
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
