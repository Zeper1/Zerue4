import 'package:cloud_firestore/cloud_firestore.dart';

class ShootOrder {
  final String date;
  final String? pdfUrl;
  final ParsedOrder? parsed;

  ShootOrder({required this.date, this.pdfUrl, this.parsed});

  factory ShootOrder.fromFirestore(DocumentSnapshot doc) {
    Map data = doc.data() as Map<String, dynamic>;
    return ShootOrder(
      date: doc.id,
      pdfUrl: data['pdfUrl'],
      parsed:
          data['parsed'] != null ? ParsedOrder.fromMap(data['parsed']) : null,
    );
  }
}

class ParsedOrder {
  final Map<String, String> callTimesByUser;
  final List<String> phones;
  final List<String> notes;
  final List<Location> locations;

  ParsedOrder({
    required this.callTimesByUser,
    required this.phones,
    required this.notes,
    required this.locations,
  });

  factory ParsedOrder.fromMap(Map<String, dynamic> map) {
    return ParsedOrder(
      callTimesByUser: Map<String, String>.from(map['callTimesByUser']),
      phones: List<String>.from(map['phones']),
      notes: List<String>.from(map['notes']),
      locations: (map['locations'] as List)
          .map((location) => Location.fromMap(location))
          .toList(),
    );
  }
}

class Location {
  final String name;
  final double lat;
  final double lng;

  Location({required this.name, required this.lat, required this.lng});

  factory Location.fromMap(Map<String, dynamic> map) {
    return Location(
      name: map['name'],
      lat: (map['lat'] as num).toDouble(),
      lng: (map['lng'] as num).toDouble(),
    );
  }
}
