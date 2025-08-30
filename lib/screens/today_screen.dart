import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:nfc_manager/nfc_manager.dart';
import 'package:zerue_app/models/user.dart';
import 'package:zerue_app/models/shift.dart';
import 'package:zerue_app/models/workday.dart';
import 'package:zerue_app/providers/date_provider.dart';
import 'package:zerue_app/services/db.dart';
import 'package:zerue_app/utils/timecalc.dart';

class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key});

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  final db = DatabaseService();
  final uid = FirebaseAuth.instance.currentUser!.uid;

  // Form state controllers
  Shift? _selectedShift;
  bool _precallOn = false;
  final _precallController = TextEditingController(text: '0');
  final _mealController = TextEditingController(text: '0');
  TimeOfDay? _manualInTime;

  late Future<AppUser?> _userFuture;

  @override
  void initState() {
    super.initState();
    _userFuture = db.getUser(uid);
  }

  @override
  void dispose() {
    _precallController.dispose();
    _mealController.dispose();
    super.dispose();
  }

  void _updateFormForShift(Shift? shift) {
    if (shift == null || !mounted) return;
    setState(() {
      _selectedShift = shift;
      // defaultMealMinutes es no nulo en tu modelo → sin ??
      _mealController.text = shift.defaultMealMinutes.toString();
    });
  }

  Future<void> _startShift(String projectId, DateTime date) async {
    if (_selectedShift == null) {
      _showError('Por favor, selecciona un turno.');
      return;
    }
    // id es no nulo (String) en tu modelo; opcionalmente validamos vacío
    final shiftId = _selectedShift!.id;
    if (shiftId.isEmpty) {
      _showError('El turno seleccionado no es válido (ID vacío).');
      return;
    }
    if (_manualInTime == null) {
      _showError('Por favor, selecciona una hora de entrada.');
      return;
    }

    final inDateTime = DateTime(
      date.year,
      date.month,
      date.day,
      _manualInTime!.hour,
      _manualInTime!.minute,
    );
    final events = [
      Event(kind: 'IN', ts: Timestamp.fromDate(inDateTime), source: 'MANUAL')
    ];

    final workday = Workday(
      id: '${uid}_${DateFormat('yyyyMMdd').format(date)}',
      uid: uid,
      date: DateFormat('yyyy-MM-dd').format(date),
      shiftId: shiftId,
      precallMinutes: _precallOn ? (int.tryParse(_precallController.text) ?? 0) : 0,
      mealMinutes: int.tryParse(_mealController.text) ?? 0,
      events: events,
      totals: Totals(), // Se calculará al hacer clock-out
      adjustments: [],
      status: 'started',
    );

    await db.setWorkday(projectId, workday);
    _showError('Jornada iniciada con éxito.');
  }

  Future<void> _clockOutWithNFC(String projectId, Workday workday) async {
    final isAvailable = await NfcManager.instance.isAvailable();
    if (!isAvailable) {
      _showError('NFC no está disponible en este dispositivo.');
      return;
    }

    _showError('Acerca la etiqueta NFC para fichar la SALIDA...');

    NfcManager.instance.startSession(
      // Set<NfcPollingOption>, no List
      pollingOptions: NfcPollingOption.values.toSet(),
      onDiscovered: (NfcTag tag) async {
        try {
          final outEvent = Event(kind: 'OUT', ts: Timestamp.now(), source: 'NFC');
          final updatedEvents = List<Event>.from(workday.events)..add(outEvent);

          // _selectedShift se alinea con workday.shiftId en build()
          final totals = calculateWorkdayTotals(
            events: updatedEvents,
            shift: _selectedShift!,
            precallMinutes: workday.precallMinutes,
            mealMinutes: workday.mealMinutes,
          );

          final updatedWorkday = Workday(
            id: workday.id,
            uid: workday.uid,
            date: workday.date,
            shiftId: workday.shiftId,
            precallMinutes: workday.precallMinutes,
            mealMinutes: workday.mealMinutes,
            events: updatedEvents,
            totals: totals,
            adjustments: [],
            status: 'confirmed',
          );

          await db.setWorkday(projectId, updatedWorkday);
          _showError('Salida registrada y día calculado con éxito.');
        } finally {
          NfcManager.instance.stopSession();
        }
      },
    );
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final dateProvider = Provider.of<DateProvider>(context);
    final selectedDate = dateProvider.selectedDate;

    return FutureBuilder<AppUser?>(
      future: _userFuture,
      builder: (context, userSnapshot) {
        if (!userSnapshot.hasData || userSnapshot.data?.activeProjectId == null) {
          return const Center(child: CircularProgressIndicator());
        }

        final String projectId = userSnapshot.data!.activeProjectId!;

        final workdayId = '${uid}_${DateFormat('yyyyMMdd').format(selectedDate)}';

        return StreamBuilder<Workday?>(
          stream: db.streamWorkday(projectId, workdayId),
          builder: (context, workdaySnapshot) {
            final workday = workdaySnapshot.data;
            final bool isShiftStarted =
                workday != null && workday.events.any((e) => e.kind == 'IN');

            return Scaffold(
              body: StreamBuilder<List<Shift>>(
                stream: db.streamShifts(projectId),
                builder: (context, shiftSnapshot) {
                  if (!shiftSnapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final shifts = shiftSnapshot.data!;
                  if (_selectedShift == null && shifts.isNotEmpty) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      _updateFormForShift(shifts.first);
                    });
                  }

                  if (isShiftStarted && _selectedShift?.id != workday.shiftId) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      _updateFormForShift(
                        shifts.firstWhere((s) => s.id == workday.shiftId),
                      );
                    });
                  }

                  return ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      if (!isShiftStarted)
                        ..._buildStartShiftForm(projectId, selectedDate, shifts),
                      if (isShiftStarted) ..._buildEndShiftView(projectId, workday),
                    ],
                  );
                },
              ),
            );
          },
        );
      },
    );
  }

  List<Widget> _buildStartShiftForm(
    String projectId,
    DateTime selectedDate,
    List<Shift> shifts,
  ) {
    return [
      DropdownButtonFormField<Shift>(
        value: _selectedShift,
        items: shifts
            .map((shift) => DropdownMenuItem(
                  value: shift,
                  // name es no nulo → sin ??
                  child: Text(shift.name),
                ))
            .toList(),
        onChanged: (shift) => _updateFormForShift(shift),
        decoration: const InputDecoration(
          labelText: 'Tipo de Turno',
          border: OutlineInputBorder(),
        ),
      ),
      const SizedBox(height: 16),
      TextFormField(
        controller: _mealController,
        decoration: const InputDecoration(
          labelText: 'Comida (minutos)',
          border: OutlineInputBorder(),
        ),
        keyboardType: TextInputType.number,
      ),
      const SizedBox(height: 16),
      SwitchListTile(
        title: const Text('Precall'),
        value: _precallOn,
        onChanged: (value) => setState(() => _precallOn = value),
      ),
      if (_precallOn)
        Padding(
          padding: const EdgeInsets.only(top: 8.0),
          child: TextFormField(
            controller: _precallController,
            decoration: const InputDecoration(
              labelText: 'Precall (minutos)',
              border: OutlineInputBorder(),
            ),
            keyboardType: TextInputType.number,
          ),
        ),
      const SizedBox(height: 16),
      ListTile(
        title: Text(
          'Hora de Entrada: ${_manualInTime?.format(context) ?? "No seleccionada"}',
        ),
        trailing: const Icon(Icons.access_time),
        onTap: () async {
          final time = await showTimePicker(
            context: context,
            initialTime: TimeOfDay.now(),
          );
          if (time != null) setState(() => _manualInTime = time);
        },
      ),
      const SizedBox(height: 24),
      ElevatedButton(
        onPressed: () => _startShift(projectId, selectedDate),
        child: const Text('Iniciar Jornada'),
      ),
    ];
  }

  List<Widget> _buildEndShiftView(String projectId, Workday workday) {
    return [
      Text('Jornada Iniciada', style: Theme.of(context).textTheme.headlineSmall),
      const Divider(height: 24),
      ...workday.events.map(
        (event) => ListTile(
          title: Text('${event.kind} (${event.source})'),
          trailing: Text(DateFormat.Hm().format(event.ts.toDate())),
        ),
      ),
      const SizedBox(height: 24),
      ElevatedButton(
        style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
        onPressed: () => _clockOutWithNFC(projectId, workday),
        child: const Text('Fichar Salida con NFC'),
      ),
      const SizedBox(height: 24),
      _buildTotalsView(workday.totals),
    ];
  }

  Widget _buildTotalsView(Totals totals) {
    if (totals.workedMin == 0) return const SizedBox.shrink();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Resultados del Día', style: Theme.of(context).textTheme.titleLarge),
            const Divider(height: 20),
            Text('Trabajado: ${totals.workedMin} min'),
            Text('Base: ${totals.baseMin} min'),
            Text('Banco 1x: ${totals.bank1xMin} min'),
            Text('Banco 1.5x: ${totals.bank15Min} min'),
            Text('Compensado 1.5x: ${totals.comp15Min.toStringAsFixed(2)} min'),
            Text('Deuda: ${totals.debtMin} min'),
          ],
        ),
      ),
    );
  }
}
