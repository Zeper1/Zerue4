import 'package:cloud_firestore/cloud_firestore.dart';

class Project {
  final String id;
  final String name;
  final String status;
  final Timestamp createdAt;

  Project({
    required this.id,
    required this.name,
    this.status = 'active',
    required this.createdAt,
  });

  factory Project.fromFirestore(DocumentSnapshot doc) {
    Map data = doc.data() as Map<String, dynamic>;
    return Project(
      id: doc.id,
      name: data['name'],
      status: data['status'] ?? 'active',
      createdAt: data['createdAt'],
    );
  }
}
