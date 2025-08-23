import 'package:cloud_firestore/cloud_firestore.dart';

class Workday {
  final String id;
  final String uid;
  final String date;
  final String ruleSetKey;
  final List<Event> events;
  final Totals totals;
  final String status;
  final List<Adjustment> adjustments;

  Workday({
    required this.id,
    required this.uid,
    required this.date,
    required this.ruleSetKey,
    required this.events,
    required this.totals,
    this.status = 'draft',
    required this.adjustments,
  });

  factory Workday.fromFirestore(DocumentSnapshot doc) {
    Map data = doc.data() as Map<String, dynamic>;
    return Workday(
      id: doc.id,
      uid: data['uid'],
      date: data['date'],
      ruleSetKey: data['ruleSetKey'],
      events:
          (data['events'] as List).map((event) => Event.fromMap(event)).toList(),
      totals: Totals.fromMap(data['totals']),
      status: data['status'] ?? 'draft',
      adjustments: (data['adjustments'] as List)
          .map((adj) => Adjustment.fromMap(adj))
          .toList(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'date': date,
      'ruleSetKey': ruleSetKey,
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
  final int extra1Min;
  final int extra2Min;
  final int debtMin;

  Totals({
    this.workedMin = 0,
    this.baseMin = 0,
    this.extra1Min = 0,
    this.extra2Min = 0,
    this.debtMin = 0,
  });

  factory Totals.fromMap(Map<String, dynamic> map) {
    return Totals(
      workedMin: map['workedMin'] ?? 0,
      baseMin: map['baseMin'] ?? 0,
      extra1Min: map['extra1Min'] ?? 0,
      extra2Min: map['extra2Min'] ?? 0,
      debtMin: map['debtMin'] ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'workedMin': workedMin,
      'baseMin': baseMin,
      'extra1Min': extra1Min,
      'extra2Min': extra2Min,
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
