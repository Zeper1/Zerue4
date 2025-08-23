import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import 'package:myapp/screens/auth_screen.dart';
import 'package:myapp/screens/home_screen.dart';
import 'firebase_options.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  if (kDebugMode) {
    await _seedDemoData();
  }

  runApp(const MyApp());
}

Future<void> _seedDemoData() async {
  final db = FirebaseFirestore.instance;
  final auth = FirebaseAuth.instance;

  // Create demo project if it doesn't exist
  final projectRef = db.collection('projects').doc('demo-project');
  if (!(await projectRef.get()).exists) {
    await projectRef.set({
      'name': 'Demo Project',
      'status': 'active',
      'createdAt': Timestamp.now(),
    });
  }

  // Create rulesets
  final rulesetsRef = projectRef.collection('rulesets');
  await rulesetsRef.doc('plato').set({
    'name': 'Plató 9h',
    'base_hours': 9,
    'meal_break_required_minutes': 30,
    'rounding_minutes': 5,
    'overtime_tiers': [{'gt_hours': 9, 'label': 'extra1'}, {'gt_hours': 10, 'label': 'extra2'}]
  });
    await rulesetsRef.doc('exterior').set({
    'name': 'Exterior 10h',
    'base_hours': 10,
    'meal_break_required_minutes': 60,
    'rounding_minutes': 15,
    'overtime_tiers': [{'gt_hours': 10, 'label': 'extra1'}, {'gt_hours': 12, 'label': 'extra2'}]
  });
  await rulesetsRef.doc('turno').set({
    'name': 'Turno 8h',
    'base_hours': 8,
    'meal_break_required_minutes': 30,
    'rounding_minutes': 0,
    'overtime_tiers': [{'gt_hours': 8, 'label': 'extra1'}]
  });

  // Create schedule and order for today
  if (auth.currentUser != null) {
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final scheduleRef = projectRef.collection('schedules').doc(today);
    await scheduleRef.set({
      'type': 'plato',
      'assignments': {
        auth.currentUser!.uid: {'stage': 'Plató A', 'shift': '08:00-17:00'}
      },
      'locations': [
        {'name': 'Plató A', 'lat': 40.416775, 'lng': -3.703790, 'radius_m': 100}
      ]
    });

    final orderRef = projectRef.collection('orders').doc(today);
    await orderRef.set({
      'pdfUrl': '',
      'parsed': {
        'callTimesByUser': {auth.currentUser!.uid: '07:30'},
        'phones': [],
        'notes': [],
        'locations': []
      }
    });
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Zerue App',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepPurple,
          brightness: Brightness.light,
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepPurple,
          brightness: Brightness.dark,
        ),
      ),
      themeMode: ThemeMode.dark,
      routerConfig: _router,
    );
  }
}

final _router = GoRouter(
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          if (snapshot.hasData) {
            return const HomeScreen();
          }
          return const AuthScreen();
        },
      ),
    ),
  ],
);
