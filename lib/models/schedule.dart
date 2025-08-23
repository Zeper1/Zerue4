import 'package:cloud_firestore/cloud_firestore.dart';

class Schedule {
  final String date;
  final String type;
  final Map<String, Assignment> assignments;
  final List<Location> locations;

  Schedule({
    required this.date,
    required this.type,
    required this.assignments,
    required this.locations,
  });

  factory Schedule.fromFirestore(DocumentSnapshot doc) {
    Map data = doc.data() as Map<String, dynamic>;
    return Schedule(
      date: doc.id,
      type: data['type'],
      assignments: (data['assignments'] as Map).map(
        (key, value) => MapEntry(key, Assignment.fromMap(value)),
      ),
      locations: (data['locations'] as List)
          .map((location) => Location.fromMap(location))
          .toList(),
    );
  }
}

class Assignment {
  final String stage;
  final String shift;

  Assignment({required this.stage, required this.shift});

  factory Assignment.fromMap(Map<String, dynamic> map) {
    return Assignment(
      stage: map['stage'],
      shift: map['shift'],
    );
  }
}

class Location {
  final String name;
  final double lat;
  final double lng;
  final double radiusM;

  Location({
    required this.name,
    required this.lat,
    required this.lng,
    required this.radiusM,
  });

  factory Location.fromMap(Map<String, dynamic> map) {
    return Location(
      name: map['name'],
      lat: (map['lat'] as num).toDouble(),
      lng: (map['lng'] as num).toDouble(),
      radiusM: (map['radius_m'] as num).toDouble(),
    );
  }
}
