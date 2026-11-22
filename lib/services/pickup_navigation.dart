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

Uri pickupDirections(List<CollectionRequest> stops) {
  if (stops.isEmpty || stops.length > 4) {
    throw const WorkflowFailure(
      'Choose between one and four stops for a navigation group.',
    );
  }
  return Uri.https('www.google.com', '/maps/dir/', {
    'api': '1',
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

List<List<CollectionRequest>> navigationGroups(List<CollectionRequest> stops) =>
    [
      for (var i = 0; i < stops.length; i += 4)
        stops.sublist(i, (i + 4).clamp(0, stops.length)),
    ];
