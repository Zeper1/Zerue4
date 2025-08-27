import 'package:cloud_firestore/cloud_firestore.dart';

class Shift {
  final String id;
  final String name;
  final double baseHours;
  final int defaultMealMinutes;
  final double overrunMultiplier;
  final int roundingMinutesEnd;

  Shift({
    required this.id,
    required this.name,
    this.baseHours = 8.0,
    this.defaultMealMinutes = 60,
    this.overrunMultiplier = 1.5,
    this.roundingMinutesEnd = 5,
  });

  factory Shift.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return Shift(
      id: doc.id,
      name: data['name'] ?? 'Turno Estándar',
      baseHours: (data['base_hours'] ?? 8.0).toDouble(),
      defaultMealMinutes: (data['default_meal_minutes'] ?? 60).toInt(),
      overrunMultiplier: (data['overrun_multiplier'] ?? 1.5).toDouble(),
      roundingMinutesEnd: (data['rounding_minutes_end'] ?? 5).toInt(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'base_hours': baseHours,
      'default_meal_minutes': defaultMealMinutes,
      'overrun_multiplier': overrunMultiplier,
      'rounding_minutes_end': roundingMinutesEnd,
    };
  }
}
