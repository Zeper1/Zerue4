import 'package:cloud_firestore/cloud_firestore.dart';

class Workday {
  final String id;
  final String uid;
  final String date;
  final String? shiftId; // Link to the shift template
  final int precallMinutes;
  final int mealMinutes;
  final List<Event> events;
  final Totals totals;
  final String status;
  final List<Adjustment> adjustments;

  Workday({
    required this.id,
    required this.uid,
    required this.date,
    this.shiftId,
    this.precallMinutes = 0,
    this.mealMinutes = 0,
    required this.events,
    required this.totals,
    this.status = 'draft',
    required this.adjustments,
  });

  factory Workday.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return Workday(
      id: doc.id,
      uid: data['uid'],
      date: data['date'],
      shiftId: data['shiftId'],
      precallMinutes: (data['precallMinutes'] ?? 0).toInt(),
      mealMinutes: (data['mealMinutes'] ?? 0).toInt(),
      events: (data['events'] as List).map((event) => Event.fromMap(event)).toList(),
      totals: Totals.fromMap(data['totals']),
      status: data['status'] ?? 'draft',
      adjustments: (data['adjustments'] as List? ?? []).map((adj) => Adjustment.fromMap(adj)).toList(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'date': date,
      'shiftId': shiftId,
      'precallMinutes': precallMinutes,
      'mealMinutes': mealMinutes,
      'events': events.map((e) => e.toMap()).toList(),
      'totals': totals.toMap(),
      'status': status,
      'adjustments': adjustments.map((e) => e.toMap()).toList(),
    };
  }
}

class Event {
  final String kind;
  final Timestamp ts;
  final String source;
  final double? lat;
  final double? lng;

  Event({
    required this.kind,
    required this.ts,
    required this.source,
    this.lat,
    this.lng,
  });

   factory Event.fromMap(Map<String, dynamic> map) {
    return Event(
      kind: map['kind'],
      ts: map['ts'],
      source: map['source'],
      lat: (map['lat'] as num?)?.toDouble(),
      lng: (map['lng'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'kind': kind,
      'ts': ts,
      'source': source,
      'lat': lat,
      'lng': lng,
    };
  }
}

class Totals {
  final int workedMin;
  final int baseMin;
  final int bank1xMin;
  final int bank15Min;
  final double comp15Min;
  final int debtMin;

  Totals({
    this.workedMin = 0,
    this.baseMin = 0,
    this.bank1xMin = 0,
    this.bank15Min = 0,
    this.comp15Min = 0.0,
    this.debtMin = 0,
  });

  factory Totals.fromMap(Map<String, dynamic> map) {
    return Totals(
      workedMin: (map['workedMin'] ?? 0).toInt(),
      baseMin: (map['baseMin'] ?? 0).toInt(),
      bank1xMin: (map['bank1xMin'] ?? 0).toInt(),
      bank15Min: (map['bank15Min'] ?? 0).toInt(),
      comp15Min: (map['comp15Min'] ?? 0.0).toDouble(),
      debtMin: (map['debtMin'] ?? 0).toInt(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'workedMin': workedMin,
      'baseMin': baseMin,
      'bank1xMin': bank1xMin,
      'bank15Min': bank15Min,
      'comp15Min': comp15Min,
      'debtMin': debtMin,
    };
  }
}

class Adjustment {
  final String by;
  final String note;
  final Timestamp at;

  Adjustment({required this.by, required this.note, required this.at});

  factory Adjustment.fromMap(Map<String, dynamic> map) {
    return Adjustment(
      by: map['by'],
      note: map['note'],
      at: map['at'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'by': by,
      'note': note,
      'at': at,
    };
  }
}
