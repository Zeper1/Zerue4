import 'package:cloud_firestore/cloud_firestore.dart';

class RuleSet {
  final String key;
  final String name;
  final double baseHours;
  final int mealBreakRequiredMinutes;
  final int roundingMinutes;
  final List<OvertimeTier> overtimeTiers;

  RuleSet({
    required this.key,
    required this.name,
    required this.baseHours,
    required this.mealBreakRequiredMinutes,
    required this.roundingMinutes,
    required this.overtimeTiers,
  });

  factory RuleSet.fromFirestore(DocumentSnapshot doc) {
    Map data = doc.data() as Map<String, dynamic>;
    return RuleSet(
      key: doc.id,
      name: data['name'],
      baseHours: (data['base_hours'] as num).toDouble(),
      mealBreakRequiredMinutes: data['meal_break_required_minutes'],
      roundingMinutes: data['rounding_minutes'],
      overtimeTiers: (data['overtime_tiers'] as List)
          .map((tier) => OvertimeTier.fromMap(tier))
          .toList(),
    );
  }
}

class OvertimeTier {
  final double gtHours;
  final String label;

  OvertimeTier({required this.gtHours, required this.label});

  factory OvertimeTier.fromMap(Map<String, dynamic> map) {
    return OvertimeTier(
      gtHours: (map['gt_hours'] as num).toDouble(),
      label: map['label'],
    );
  }
}
