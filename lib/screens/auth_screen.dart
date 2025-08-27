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
  final _db = DatabaseService();
  bool _isLoading = false;

  Future<void> _signIn() async {
    if (!_validateForm()) return;

    setState(() => _isLoading = true);
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
    } on FirebaseAuthException catch (e) {
      _handleAuthError(e);
    } catch (e) {
      _showError('Ocurrió un error inesperado.');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _signUp() async {
    if (!_validateForm()) return;

    setState(() => _isLoading = true);
    try {
      final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
      await _onNewUserCreated(cred.user);
    } on FirebaseAuthException catch (e) {
      _handleAuthError(e);
    } catch (e) {
      _showError('Ocurrió un error inesperado.');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  bool _validateForm() {
    if (_formKey.currentState?.validate() ?? false) {
      return true;
    }
    return false;
  }

  void _handleAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        _showError('Email o contraseña incorrectos.');
        break;
      case 'email-already-in-use':
        _showError('Este email ya está registrado. Por favor, inicia sesión.');
        break;
      case 'weak-password':
        _showError('La contraseña es demasiado débil.');
        break;
      case 'invalid-email':
        _showError('El formato del email no es válido.');
        break;
      case 'user-disabled':
        _showError('Esta cuenta ha sido deshabilitada.');
        break;
      case 'too-many-requests':
        _showError('Demasiados intentos. Prueba más tarde.');
        break;
      case 'network-request-failed':
        _showError('Error de red. Comprueba tu conexión a internet.');
        break;
      default:
        _showError('Ha ocurrido un error: ${e.message}');
    }
  }

  void _showError(String msg) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger?.showSnackBar(SnackBar(
      content: Text(msg),
      duration: const Duration(seconds: 4),
    ));
  }

  Future<void> _onNewUserCreated(User? user) async {
    if (user == null) return;

    final projectId = const Uuid().v4();
    final projectRef = FirebaseFirestore.instance.collection('projects').doc(projectId);

    await projectRef.set({
      'name': 'Mi Primer Rodaje',
      'status': 'active',
      'createdAt': Timestamp.now(),
    });

    final rulesetsRef = projectRef.collection('rulesets');
    await rulesetsRef.doc('plato').set({
      'name': 'Plató 9h', 'base_hours': 9, 'meal_break_required_minutes': 30, 'rounding_minutes': 5,
      'overtime_tiers': [{'gt_hours': 9, 'label': 'extra1'}, {'gt_hours': 10, 'label': 'extra2'}]
    });
    await rulesetsRef.doc('exterior').set({
      'name': 'Exterior 10h', 'base_hours': 10, 'meal_break_required_minutes': 60, 'rounding_minutes': 15,
      'overtime_tiers': [{'gt_hours': 10, 'label': 'extra1'}, {'gt_hours': 12, 'label': 'extra2'}]
    });
    await rulesetsRef.doc('turno').set({
      'name': 'Turno 8h', 'base_hours': 8, 'meal_break_required_minutes': 30, 'rounding_minutes': 0,
      'overtime_tiers': [{'gt_hours': 8, 'label': 'extra1'}]
    });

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
      appBar: AppBar(title: const Text('Bienvenido a Zerue')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _emailController,
                  decoration: const InputDecoration(labelText: 'Email'),
                  keyboardType: TextInputType.emailAddress,
                  validator: (value) => (value == null || !value.contains('@')) ? 'Email no válido' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _passwordController,
                  decoration: const InputDecoration(labelText: 'Contraseña'),
                  obscureText: true,
                  validator: (value) => (value == null || value.length < 6) ? 'Mínimo 6 caracteres' : null,
                ),
                const SizedBox(height: 24),
                if (_isLoading)
                  const Center(child: CircularProgressIndicator())
                else
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ElevatedButton(
                        onPressed: _signIn,
                        child: const Text('Entrar'),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton(
                        onPressed: _signUp,
                        child: const Text('Registrarse'),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
