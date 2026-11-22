import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/collection.dart';
import '../services/device_location.dart';
import '../widgets/cloud_widgets.dart';
import '../widgets/pickup_map.dart';

class LocationPickerScreen extends StatefulWidget {
  const LocationPickerScreen({
    super.key,
    this.initial,
    this.location = const DeviceLocation(),
  });
  final LatLng? initial;
  final DeviceLocation location;
  @override
  State<LocationPickerScreen> createState() => _LocationPickerScreenState();
}

class _LocationPickerScreenState extends State<LocationPickerScreen> {
  final controller = MapController();
  late LatLng? selected = widget.initial;
  bool busy = false, tileError = false;
  double? accuracy;
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> locate() async {
    setState(() => busy = true);
    try {
      final position = await widget.location.current();
      if (!mounted) return;
      final point = LatLng(position.latitude, position.longitude);
      setState(() {
        selected = point;
        accuracy = position.accuracy;
      });
      controller.move(point, 16);
    } catch (error) {
      if (mounted) showFailure(context, error);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> openGoogleMaps() async {
    final point = selected;
    if (point == null) return;
    try {
      final uri = Uri.https('www.google.com', '/maps/search/', {
        'api': '1',
        'query': '${point.latitude},${point.longitude}',
      });
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        throw const WorkflowFailure(
          'Unable to open Google Maps on this device.',
        );
      }
    } catch (error) {
      if (mounted) showFailure(context, error);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Pin pickup location')),
    body: SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Use + / − to see nearby streets, then tap the house entrance. Check the pin before saving.',
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: busy ? null : locate,
                  icon: const Icon(Icons.my_location),
                  label: Text(
                    busy ? 'Finding your location…' : 'Use my current location',
                  ),
                ),
                OutlinedButton.icon(
                  key: const Key('view-pin-google-maps'),
                  onPressed: selected == null || busy ? null : openGoogleMaps,
                  icon: const Icon(Icons.open_in_new),
                  label: const Text('View in Google Maps'),
                ),
                if (accuracy != null)
                  Text(
                    'GPS accuracy about ${accuracy!.round()} m. ${accuracy! > 100 ? 'Approximate fix; adjust the pin at the entrance.' : 'Check the home pin before saving.'}',
                    style: const TextStyle(fontSize: 12),
                  ),
                if (tileError)
                  const Text(
                    'Map tiles could not load. Check your internet connection. You can reopen the map to retry.',
                  ),
              ],
            ),
          ),
          Expanded(
            child: PickupMap(
              controller: controller,
              points: [?selected],
              markers: [
                if (selected != null) homeMarker(selected!, selected: true),
              ],
              onTap: (point) => setState(() {
                selected = point;
                accuracy = null;
              }),
              onTileError: () {
                if (!tileError && mounted) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) setState(() => tileError = true);
                  });
                }
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  selected == null
                      ? 'No home pin selected.'
                      : 'Selected: ${selected!.latitude.toStringAsFixed(6)}, ${selected!.longitude.toStringAsFixed(6)}',
                ),
                const SizedBox(height: 10),
                FilledButton(
                  onPressed: selected == null || busy
                      ? null
                      : () => Navigator.of(context).pop(selected),
                  child: const Text('Save this home pin'),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
