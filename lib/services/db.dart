import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:zerue_app/models/project.dart';
import 'package:zerue_app/models/shift.dart';
import 'package:zerue_app/models/user.dart';
import 'package:zerue_app/models/schedule.dart';
import 'package:zerue_app/models/order.dart';
import 'package:zerue_app/models/workday.dart';

class DatabaseService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // User methods
  Future<AppUser?> getUser(String uid) async {
    var snap = await _db.collection('users').doc(uid).get();
    if (!snap.exists) return null;
    return AppUser.fromFirestore(snap);
  }

  Future<void> setUser(AppUser user) {
    return _db.collection('users').doc(user.uid).set(user.toMap());
  }

  // Project methods
  Stream<Project?> streamProject(String projectId) {
    return _db
        .collection('projects')
        .doc(projectId)
        .snapshots()
        .map((snap) => snap.exists ? Project.fromFirestore(snap) : null);
  }

  Future<void> updateProject(String projectId, Map<String, dynamic> data) {
    return _db.collection('projects').doc(projectId).update(data);
  }

  // Shift methods
  Stream<List<Shift>> streamShifts(String projectId) {
    return _db
        .collection('projects')
        .doc(projectId)
        .collection('shifts')
        .snapshots()
        .map((snap) => snap.docs.map((doc) => Shift.fromFirestore(doc)).toList());
  }

  Future<void> setShift(String projectId, Shift shift) {
    return _db
        .collection('projects')
        .doc(projectId)
        .collection('shifts')
        .doc(shift.id)
        .set(shift.toMap());
  }
  
  Future<void> deleteShift(String projectId, String shiftId) {
    return _db
        .collection('projects')
        .doc(projectId)
        .collection('shifts')
        .doc(shiftId)
        .delete();
  }

  // Schedule methods
  Stream<Schedule?> streamSchedule(String projectId, String date) {
    return _db
        .collection('projects')
        .doc(projectId)
        .collection('schedules')
        .doc(date)
        .snapshots()
        .map((snap) => snap.exists ? Schedule.fromFirestore(snap) : null);
  }

  // Order methods
  Stream<ShootOrder?> streamOrder(String projectId, String date) {
    return _db
        .collection('projects')
        .doc(projectId)
        .collection('orders')
        .doc(date)
        .snapshots()
        .map((snap) => snap.exists ? ShootOrder.fromFirestore(snap) : null);
  }

  // Workday methods
  Stream<Workday?> streamWorkday(String projectId, String workdayId) {
    return _db
        .collection('projects')
        .doc(projectId)
        .collection('workdays')
        .doc(workdayId)
        .snapshots()
        .map((snap) => snap.exists ? Workday.fromFirestore(snap) : null);
  }

  Future<void> setWorkday(String projectId, Workday workday) {
    return _db
        .collection('projects')
        .doc(projectId)
        .collection('workdays')
        .doc(workday.id)
        .set(workday.toMap());
  }
}
