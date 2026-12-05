import 'package:latlong2/latlong.dart';
import '../models/collection.dart';

LatLng? pickupPoint(double? latitude, double? longitude) {
  if (latitude == null ||
      longitude == null ||
      !latitude.isFinite ||
      !longitude.isFinite ||
      latitude.abs() > 90 ||
      longitude.abs() > 180) {
    return null;
  }
  return LatLng(latitude, longitude);
}

String pickupDestination(CollectionRequest request) {
  final point = pickupPoint(request.latitude, request.longitude);
  return point == null
      ? request.address
      : '${point.latitude},${point.longitude}';
}

Uri pickupDirections(
  List<CollectionRequest> stops, {
  int maxStops = 4,
  LatLng? origin,
}) {
  if (maxStops < 1 ||
      maxStops > 9 ||
      stops.isEmpty ||
      stops.length > maxStops) {
    throw const WorkflowFailure(
      'Choose a valid number of stops for this navigation group.',
    );
  }
  if (stops.any((r) => pickupDestination(r).trim().isEmpty)) {
    throw const WorkflowFailure(
      'A pickup has no pin or address. Update it before starting the route.',
    );
  }
  return Uri.https('www.google.com', '/maps/dir/', {
    'api': '1',
    if (origin != null) 'origin': '${origin.latitude},${origin.longitude}',
    'destination': pickupDestination(stops.last),
    'travelmode': 'driving',
    'dir_action': 'navigate',
    if (stops.length > 1)
      'waypoints': stops
          .take(stops.length - 1)
          .map(pickupDestination)
          .join('|'),
  });
}

// Native Maps allows nine destinations; mobile browser supports four.
// Keep every stop in order, including when encoded addresses fill the URL.
List<List<CollectionRequest>> navigationGroups(
  List<CollectionRequest> stops, {
  int maxStops = 4,
  LatLng? origin,
}) {
  if (maxStops < 1 || maxStops > 9) throw ArgumentError.value(maxStops);
  final groups = <List<CollectionRequest>>[];
  var current = <CollectionRequest>[];
  for (final stop in stops) {
    final partOrigin = groups.isEmpty ? origin : null;
    if (pickupDirections(
          [stop],
          maxStops: maxStops,
          origin: current.isEmpty ? partOrigin : null,
        ).toString().length >
        2000) {
      throw const WorkflowFailure(
        'A pickup address is too long for Google Maps. Save a home pin and try again.',
      );
    }
    final candidate = [...current, stop];
    if (candidate.length > maxStops ||
        pickupDirections(
              candidate,
              maxStops: maxStops,
              origin: partOrigin,
            ).toString().length >
            2000) {
      groups.add(current);
      current = [stop];
    } else {
      current = candidate;
    }
  }
  if (current.isNotEmpty) groups.add(current);
  return groups;
}

List<CollectionRequest> pendingRouteStops(
  UserProfile user,
  List<CollectionRequest> requests, {
  String? tripId,
}) {
  if (![UserRole.collector, UserRole.coordinator].contains(user.role)) {
    return [];
  }
  return requests
      .where(
        (r) =>
            r.status == 'scheduled' &&
            (tripId == null || r.tripId == tripId) &&
            (user.role != UserRole.collector || r.collectorId == user.id),
      )
      .toList()
    ..sort((a, b) {
      final date = (a.confirmedDate ?? DateTime(2100)).compareTo(
        b.confirmedDate ?? DateTime(2100),
      );
      return date == 0 ? a.reference.compareTo(b.reference) : date;
    });
}

Map<String, List<CollectionRequest>> routeTrips(List<CollectionRequest> stops) {
  final trips = <String, List<CollectionRequest>>{};
  for (final stop in stops) {
    final key = stop.tripId ?? '${stop.area}/${stop.confirmedDate}';
    (trips[key] ??= []).add(stop);
  }
  return trips;
}
