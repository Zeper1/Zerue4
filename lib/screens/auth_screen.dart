import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:zerue_app/services/db.dart';
import 'package:zerue_app/models/user.dart';
import 'package:uuid/uuid.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _auth = FirebaseAuth.instance;
  final _db = DatabaseService();
  bool _isLoading = false;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    setState(() {
      _isLoading = true;
    });

    try {
      UserCredential userCredential;
      try {
        userCredential = await _auth.signInWithEmailAndPassword(
          email: _emailController.text,
          password: _passwordController.text,
        );
      } on FirebaseAuthException catch (e) {
        if (e.code == 'user-not-found') {
          userCredential = await _auth.createUserWithEmailAndPassword(
            email: _emailController.text,
            password: _passwordController.text,
          );
          await _onNewUserCreated(userCredential.user!);
        } else {
          rethrow;
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _onNewUserCreated(User user) async {
    // 1. Create a personal project for the new user
    final projectId = const Uuid().v4();
    final projectRef = FirebaseFirestore.instance.collection('projects').doc(projectId);

    await projectRef.set({
      'name': 'Mi Primer Rodaje',
      'status': 'active',
      'createdAt': Timestamp.now(),
    });

    // 2. Add default rulesets to the new project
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

    // 3. Create the user document and link it to the project
    AppUser appUser = AppUser(
      uid: user.uid,
      email: user.email,
      displayName: user.email?.split('@')[0],
      activeProjectId: projectId,
    );
    await _db.setUser(appUser);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Login / Registro')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TextFormField(
                controller: _emailController,
                decoration: const InputDecoration(labelText: 'Email'),
                validator: (value) {
                  if (value == null || !value.contains('@')) {
                    return 'Please enter a valid email';
                  }
                  return null;
                },
              ),
              TextFormField(
                controller: _passwordController,
                decoration: const InputDecoration(labelText: 'Password'),
                obscureText: true,
                validator: (value) {
                  if (value == null || value.length < 6) {
                    return 'Password must be at least 6 characters long';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),
              if (_isLoading)
                const CircularProgressIndicator()
              else
                ElevatedButton(
                  onPressed: _submit,
                  child: const Text('Entrar / Registrarse'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
