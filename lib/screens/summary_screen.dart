// lib/screens/summary_screen.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:zerue_app/models/workday.dart';
import 'package:zerue_app/services/db.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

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

    final todayId = DateFormat('yyyyMMdd').format(DateTime.now());
    final workdayId = '${uid}_$todayId';

    db.streamWorkday(activeProjectId!, workdayId).listen((workday) {
      if (!mounted) return;
      if (workday != null) {
        setState(() => _workdays = [workday]);
      }
    });
  }

  Future<void> _exportCsv() async {
    // Capturamos objetos derivados de context ANTES de los awaits
    final box = context.findRenderObject() as RenderBox?;
    final shareOrigin =
        box != null ? (box.localToGlobal(Offset.zero) & box.size) : null;
    final messenger = ScaffoldMessenger.maybeOf(context);

    // Generar CSV
    final buffer = StringBuffer('Date,Worked,Base,Extra1,Extra2,Debt\n');
    for (final w in _workdays) {
      buffer.writeln(
        '${w.date},${w.totals.workedMin},${w.totals.baseMin},'
        '${w.totals.extra1Min},${w.totals.extra2Min},${w.totals.debtMin}',
      );
    }

    try {
      // Guardar fichero
      final directory = await getApplicationDocumentsDirectory();
      final file = File('${directory.path}/summary.csv');
      await file.writeAsString(buffer.toString());

      if (!mounted) return;

      // Compartir con API moderna de share_plus (v11+)
      final params = ShareParams(
        files: [XFile(file.path)],
        text: 'Resumen de horas',
        subject: 'summary.csv',
        sharePositionOrigin: shareOrigin, // útil/obligatorio en iPad
      );

      await SharePlus.instance.share(params);

      // Aviso de éxito (capturado antes de los awaits)
      messenger?.showSnackBar(
        const SnackBar(content: Text('CSV exportado y listo para compartir.')),
      );
    } catch (e) {
      // Aviso de error sin usar context tras awaits
      messenger?.showSnackBar(
        SnackBar(content: Text('Error al exportar: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final Totals todayTotals =
        _workdays.isNotEmpty ? _workdays.first.totals : Totals();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Summary'),
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: _exportCsv,
            tooltip: 'Exportar CSV',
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
                    Text(
                      'Today',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    Text('Worked: ${todayTotals.workedMin} min'),
                    Text('Base: ${todayTotals.baseMin} min'),
                    Text('Extra 1: ${todayTotals.extra1Min} min'),
                    Text('Extra 2: ${todayTotals.extra2Min} min'),
                    Text('Debt: ${todayTotals.debtMin} min'),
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
