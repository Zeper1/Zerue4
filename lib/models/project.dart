import 'package:cloud_firestore/cloud_firestore.dart';

class Project {
  final String id;
  final String name;
  final String status;
  final Timestamp createdAt;
  final int weeklyStandardHours;
  final int dailyStandardHours;

  Project({
    required this.id,
    required this.name,
    this.status = 'active',
    required this.createdAt,
    this.weeklyStandardHours = 40,
    this.dailyStandardHours = 8,
  });

  factory Project.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return Project(
      id: doc.id,
      name: data['name'] ?? '',
      status: data['status'] ?? 'active',
      createdAt: data['createdAt'] ?? Timestamp.now(),
      weeklyStandardHours: (data['weekly_standard_hours'] ?? 40).toInt(),
      dailyStandardHours: (data['daily_standard_hours'] ?? 8).toInt(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'status': status,
      'createdAt': createdAt,
      'weekly_standard_hours': weeklyStandardHours,
      'daily_standard_hours': dailyStandardHours,
    };
  }
}
