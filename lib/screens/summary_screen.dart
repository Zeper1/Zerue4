import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:zerue_app/models/workday.dart';
import 'package:zerue_app/services/db.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart'; // XFile viene re-exportado aquí

class SummaryScreen extends StatefulWidget {
  const SummaryScreen({super.key});

  @override
  State<SummaryScreen> createState() => _SummaryScreenState();
}

class _SummaryScreenState extends State<SummaryScreen> {
  final db = DatabaseService();
  final uid = FirebaseAuth.instance.currentUser!.uid;
  String? activeProjectId;
  List<Workday> _workdays = [];

  @override
  void initState() {
    super.initState();
    _getActiveProjectId();
  }

  Future<void> _getActiveProjectId() async {
    final user = await db.getUser(uid);
    if (mounted) {
      setState(() {
        activeProjectId = user?.activeProjectId;
      });
    }
    _fetchWorkdays();
  }

  void _fetchWorkdays() {
    if (activeProjectId == null) return;
    final workdayId = '${uid}_${DateFormat('yyyyMMdd').format(DateTime.now())}';
    db.streamWorkday(activeProjectId!, workdayId).listen((workday) {
      if (workday != null && mounted) {
        setState(() {
          _workdays = [workday];
        });
      }
    });
  }

  Future<void> _exportCsv() async {
    // 1) Capturar el origen del share ANTES de cualquier await (evita use_build_context_synchronously)
    final renderBox = mounted ? context.findRenderObject() as RenderBox? : null;
    final Rect? shareOrigin = renderBox != null
        ? (renderBox.localToGlobal(Offset.zero) & renderBox.size)
        : null;

    // 2) Generar CSV
    final buffer = StringBuffer('Date,Worked,Base,Bank1x,Bank1.5x,Comp1.5x,Debt\n');
    for (final workday in _workdays) {
      buffer.writeln(
        '${workday.date},'
        '${workday.totals.workedMin},'
        '${workday.totals.baseMin},'
        '${workday.totals.bank1xMin},'
        '${workday.totals.bank15Min},'
        '${workday.totals.comp15Min},'
        '${workday.totals.debtMin}',
      );
    }

    // 3) Escribir archivo
    final directory = await getApplicationDocumentsDirectory();
    final file = File('${directory.path}/summary.csv');
    await file.writeAsString(buffer.toString());

    // 4) Verificar que el widget sigue montado antes de usar cualquier cosa relacionada con UI
    if (!mounted) return;

    // 5) Compartir
    final params = ShareParams(
      files: [XFile(file.path)],
      text: 'Resumen de horas',
      subject: 'summary.csv',
      sharePositionOrigin: shareOrigin,
    );

    await SharePlus.instance.share(params);
  }

  @override
  Widget build(BuildContext context) {
    final Totals todayTotals = _workdays.isNotEmpty ? _workdays.first.totals : Totals();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Resumen'),
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: _exportCsv,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Totales de Hoy', style: Theme.of(context).textTheme.headlineSmall),
                    const Divider(height: 20),
                    Text('Trabajado: ${todayTotals.workedMin} min'),
                    Text('Base: ${todayTotals.baseMin} min'),
                    Text('Banco 1x: ${todayTotals.bank1xMin} min'),
                    Text('Banco 1.5x: ${todayTotals.bank15Min} min'),
                    Text('Compensado 1.5x: ${todayTotals.comp15Min} min'),
                    Text('Deuda: ${todayTotals.debtMin} min'),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
