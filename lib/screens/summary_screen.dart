import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:myapp/models/workday.dart';
import 'package:myapp/services/db.dart';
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
    var user = await db.getUser(uid);
    if (mounted) {
      setState(() {
        activeProjectId = user?.activeProjectId;
      });
    }
    _fetchWorkdays();
  }

  void _fetchWorkdays() {
    if (activeProjectId == null) return;
    String workdayId = '${uid}_${DateFormat('yyyyMMdd').format(DateTime.now())}';
    db.streamWorkday(activeProjectId!, workdayId).listen((workday) {
      if (workday != null && mounted) {
        setState(() {
          _workdays = [workday];
        });
      }
    });
  }

  Future<void> _exportCsv() async {
    // 1) Capturamos el rect de origen de compartición ANTES de cualquier await
    final box = context.findRenderObject() as RenderBox?;
    final shareOrigin = box != null
        ? (box.localToGlobal(Offset.zero) & box.size)
        : null;

    // 2) Generamos CSV
    String csv = 'Date,Worked,Base,Extra1,Extra2,Debt\n';
    for (var workday in _workdays) {
      csv +=
          '${workday.date},${workday.totals.workedMin},${workday.totals.baseMin},'
          '${workday.totals.extra1Min},${workday.totals.extra2Min},${workday.totals.debtMin}\n';
    }

    // 3) Guardamos a disco
    final directory = await getApplicationDocumentsDirectory();
    final file = File('${directory.path}/summary.csv');
    await file.writeAsString(csv);

    // 4) Seguridad extra: si el widget se desmontó durante los awaits, salimos
    if (!mounted) return;

    // 5) Compartimos con la API nueva de share_plus
    final params = ShareParams(
      files: [XFile(file.path)],
      text: 'Resumen de horas',
      subject: 'summary.csv',
      sharePositionOrigin: shareOrigin, // iPad lo requiere
    );

    await SharePlus.instance.share(params);
  }

  @override
  Widget build(BuildContext context) {
    Totals todayTotals = _workdays.isNotEmpty ? _workdays.first.totals : Totals();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Summary'),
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
                    Text('Today', style: Theme.of(context).textTheme.headlineSmall),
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
