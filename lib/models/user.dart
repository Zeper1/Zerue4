import 'package:cloud_firestore/cloud_firestore.dart';

class AppUser {
  final String uid;
  final String? displayName;
  final String? email;
  final String role;
  final String? activeProjectId;

  AppUser({
    required this.uid,
    this.displayName,
    this.email,
    this.role = 'worker',
    this.activeProjectId,
  });

  factory AppUser.fromFirestore(DocumentSnapshot doc) {
    Map data = doc.data() as Map<String, dynamic>;
    return AppUser(
      uid: doc.id,
      displayName: data['displayName'],
      email: data['email'],
      role: data['role'] ?? 'worker',
      activeProjectId: data['activeProjectId'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'displayName': displayName,
      'email': email,
      'role': role,
      'activeProjectId': activeProjectId,
    };
  }
}
