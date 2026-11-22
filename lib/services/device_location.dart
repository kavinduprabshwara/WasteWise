import 'package:geolocator/geolocator.dart';
import '../models/collection.dart';

class DeviceLocation {
  const DeviceLocation();
  Future<void> authorize() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const WorkflowFailure(
        'Turn on your phone location service, then try again.',
      );
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever) {
      throw const WorkflowFailure(
        'Location access is blocked. Allow WasteWise location access in device settings, or place the home pin manually.',
      );
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.unableToDetermine) {
      throw const WorkflowFailure(
        'Location permission was not granted. You can still place the home pin manually.',
      );
    }
  }

  Future<Position> current() async {
    await authorize();
    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 20),
      ),
    );
  }

  Stream<Position> changes() => Geolocator.getPositionStream(
    locationSettings: const LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 5,
    ),
  );
}
