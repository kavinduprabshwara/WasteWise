import 'package:cloud_firestore/cloud_firestore.dart';

enum UserRole {
  resident('Resident'),
  coordinator('Coordinator'),
  collector('Collector'),
  centre('Centre staff');

  const UserRole(this.label);
  final String label;
}

DateTime? readDate(dynamic value) => value is Timestamp ? value.toDate() : null;

class UserProfile {
  const UserProfile(this.id, this.data);
  final String id;
  final Map<String, dynamic> data;
  String get name => data['name'] as String? ?? '';
  String get email => data['email'] as String? ?? '';
  String get phone => data['phone'] as String? ?? '';
  String get address => data['address'] as String? ?? '';
  String get area => data['area'] as String? ?? '';
  double? get latitude => (data['latitude'] as num?)?.toDouble();
  double? get longitude => (data['longitude'] as num?)?.toDouble();
  UserRole get role => UserRole.values.firstWhere(
    (r) => r.name == data['role'],
    orElse: () => UserRole.resident,
  );
}

class CollectionRequest {
  const CollectionRequest(this.id, this.data);
  final String id;
  final Map<String, dynamic> data;
  String get reference =>
      'WW-${id.substring(0, id.length < 8 ? id.length : 8).toUpperCase()}';
  String get residentId => data['residentId'] as String;
  String get residentName => data['residentName'] as String;
  String get phone => data['phone'] as String;
  String get address => data['address'] as String;
  String get area => data['area'] as String;
  List<String> get materials => List<String>.from(data['materials'] as List);
  int get bags => data['bags'] as int;
  String get status => data['status'] as String;
  String get statusLabel => status[0].toUpperCase() + status.substring(1);
  DateTime? get preferredDate => readDate(data['preferredDate']);
  DateTime? get confirmedDate => readDate(data['confirmedDate']);
  DateTime? get createdAt => readDate(data['createdAt']);
  DateTime? get updatedAt => readDate(data['updatedAt']);
  DateTime? get receivedAt => readDate(data['receivedAt']);
  String get notes => data['notes'] as String? ?? '';
  String get missedReason => data['missedReason'] as String? ?? '';
  String? get collectorId => data['collectorId'] as String?;
  String? get collectorName => data['collectorName'] as String?;
  String? get tripId => data['tripId'] as String?;
  String get photo => data['photo'] as String? ?? '';
  double? get latitude => (data['latitude'] as num?)?.toDouble();
  double? get longitude => (data['longitude'] as num?)?.toDouble();
  Map<String, double> get weights => Map<String, dynamic>.from(
    data['weights'] as Map? ?? {},
  ).map((key, value) => MapEntry(key, (value as num).toDouble()));
  double get totalWeight =>
      weights.values.fold(0, (total, value) => total + value);
}

class PickupTrip {
  const PickupTrip(this.id, this.data);
  final String id;
  final Map<String, dynamic> data;
  String get name => data['name'] as String;
  String get area => data['area'] as String;
  String get collectorId => data['collectorId'] as String;
  String get collectorName => data['collectorName'] as String;
  DateTime get date => readDate(data['date'])!;
}

class WorkflowFailure implements Exception {
  const WorkflowFailure(this.message);
  final String message;
}

void validateRequestInput(Map<String, dynamic> data) {
  final materials = List<String>.from(data['materials'] as List? ?? []);
  if (materials.isEmpty ||
      materials.toSet().length != materials.length ||
      materials.any((m) => !['plastic', 'paper', 'cardboard'].contains(m))) {
    throw const WorkflowFailure('Choose at least one supported material.');
  }
  final bags = data['bags'];
  if (bags is! int || bags < 1 || bags > 10) {
    throw const WorkflowFailure('Choose 1 to 10 bags or boxes.');
  }
  if ((data['address'] as String? ?? '').trim().isEmpty ||
      (data['area'] as String? ?? '').trim().isEmpty) {
    throw const WorkflowFailure('Enter the pickup address and area.');
  }
  final lat = data['latitude'] as num?;
  final lng = data['longitude'] as num?;
  if ((lat == null) != (lng == null) ||
      (lat != null && (!lat.isFinite || lat < -90 || lat > 90)) ||
      (lng != null && (!lng.isFinite || lng < -180 || lng > 180))) {
    throw const WorkflowFailure(
      'Enter both valid latitude and longitude values, or leave both blank.',
    );
  }
  final date = data['preferredDate'];
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  if (date is! Timestamp ||
      date.toDate().isBefore(today) ||
      date.toDate().isAfter(today.add(const Duration(days: 90)))) {
    throw const WorkflowFailure(
      'Choose a preferred date within the next 90 days.',
    );
  }
}
