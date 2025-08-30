import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:zerue_app/models/project.dart';
import 'package:zerue_app/models/shift.dart';
import 'package:zerue_app/models/user.dart';
import 'package:zerue_app/services/db.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final db = DatabaseService();
  final uid = FirebaseAuth.instance.currentUser!.uid;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ajustes del Proyecto'),
      ),
      body: FutureBuilder<AppUser?>(
        future: db.getUser(uid),
        builder: (context, userSnapshot) {
          if (!userSnapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final projectId = userSnapshot.data!.activeProjectId;
          if (projectId == null) {
            return const Center(child: Text('No tienes un proyecto activo.'));
          }

          return StreamProvider<Project?>.value(
            value: db.streamProject(projectId),
            initialData: null,
            child: Consumer<Project?>(
              builder: (context, project, child) {
                if (project == null) {
                  return const Center(child: CircularProgressIndicator());
                }
                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    _buildProjectSettings(projectId, project),
                    const SizedBox(height: 24),
                    _buildShiftsSection(projectId),
                  ],
                );
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildProjectSettings(String projectId, Project project) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Cómputo Semanal', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            TextFormField(
              initialValue: project.weeklyStandardHours.toString(),
              decoration: const InputDecoration(
                labelText: 'Horas estándar semanales',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
              onFieldSubmitted: (value) {
                final hours = int.tryParse(value);
                if (hours != null) {
                  db.updateProject(projectId, {'weekly_standard_hours': hours});
                }
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              initialValue: project.dailyStandardHours.toString(),
              decoration: const InputDecoration(
                labelText: 'Horas estándar diarias (para festivos)',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
              onFieldSubmitted: (value) {
                final hours = int.tryParse(value);
                if (hours != null) {
                  db.updateProject(projectId, {'daily_standard_hours': hours});
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShiftsSection(String projectId) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Turnos / Plantillas', style: Theme.of(context).textTheme.titleLarge),
            IconButton(
              icon: const Icon(Icons.add_circle, color: Colors.deepPurple),
              onPressed: () => _showShiftDialog(context, projectId: projectId),
              tooltip: 'Añadir nuevo turno',
            ),
          ],
        ),
        const Divider(),
        StreamBuilder<List<Shift>>(
          stream: db.streamShifts(projectId),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final shifts = snapshot.data!;
            if (shifts.isEmpty) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(16.0),
                  child: Text('Aún no has creado ningún turno.'),
                ),
              );
            }
            return ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: shifts.length,
              itemBuilder: (context, index) {
                final shift = shifts[index];
                return ListTile(
                  title: Text(shift.name),
                  subtitle: Text('${shift.baseHours}h base, ${shift.defaultMealMinutes}min comida'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.grey),
                        onPressed: () => _showShiftDialog(context, projectId: projectId, shiftToEdit: shift),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.redAccent),
                        onPressed: () => db.deleteShift(projectId, shift.id),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }

  void _showShiftDialog(BuildContext context, {required String projectId, Shift? shiftToEdit}) {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController(text: shiftToEdit?.name);
    final baseHoursController = TextEditingController(text: shiftToEdit?.baseHours.toString());
    final mealController = TextEditingController(text: shiftToEdit?.defaultMealMinutes.toString());
    final multiplierController = TextEditingController(text: shiftToEdit?.overrunMultiplier.toString());
    final roundingController = TextEditingController(text: shiftToEdit?.roundingMinutesEnd.toString());

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(shiftToEdit == null ? 'Nuevo Turno' : 'Editar Turno'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(controller: nameController, decoration: const InputDecoration(labelText: 'Nombre')),
                  TextFormField(controller: baseHoursController, decoration: const InputDecoration(labelText: 'Horas Base')),
                  TextFormField(controller: mealController, decoration: const InputDecoration(labelText: 'Minutos de comida por defecto')),
                  TextFormField(controller: multiplierController, decoration: const InputDecoration(labelText: 'Multiplicador Extras (ej: 1.5)')),
                  TextFormField(controller: roundingController, decoration: const InputDecoration(labelText: 'Redondeo al final (minutos)')),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
            ElevatedButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  final shift = Shift(
                    id: shiftToEdit?.id ?? const Uuid().v4(),
                    name: nameController.text,
                    baseHours: double.tryParse(baseHoursController.text) ?? 8.0,
                    defaultMealMinutes: int.tryParse(mealController.text) ?? 60,
                    overrunMultiplier: double.tryParse(multiplierController.text) ?? 1.5,
                    roundingMinutesEnd: int.tryParse(roundingController.text) ?? 5,
                  );
                  db.setShift(projectId, shift);
                  Navigator.pop(context);
                }
              },
              child: const Text('Guardar'),
            ),
          ],
        );
      },
    );
  }
}
