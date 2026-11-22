import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

const sampleServiceCentre = LatLng(6.0535, 80.2210);

class PickupMap extends StatelessWidget {
  const PickupMap({
    super.key,
    required this.controller,
    required this.points,
    required this.markers,
    this.onTap,
    this.onReady,
    this.onGesture,
    this.onTileError,
    this.tileProvider,
  });
  final MapController controller;
  final List<LatLng> points;
  final List<Marker> markers;
  final ValueChanged<LatLng>? onTap;
  final VoidCallback? onReady, onGesture, onTileError;
  final TileProvider? tileProvider;
  @override
  Widget build(BuildContext context) => FlutterMap(
    mapController: controller,
    options: MapOptions(
      initialCenter: points.isEmpty ? sampleServiceCentre : points.first,
      initialZoom: points.isEmpty ? 12 : 16,
      initialCameraFit: points.length > 1
          ? CameraFit.bounds(
              bounds: LatLngBounds.fromPoints(points),
              padding: const EdgeInsets.all(48),
              maxZoom: 16,
            )
          : null,
      minZoom: 3,
      maxZoom: 19,
      onTap: (_, point) => onTap?.call(point),
      onMapReady: onReady,
      onPositionChanged: (_, gesture) {
        if (gesture) onGesture?.call();
      },
    ),
    children: [
      TileLayer(
        urlTemplate: const String.fromEnvironment(
          'MAP_TILE_URL',
          defaultValue: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
        ),
        userAgentPackageName: 'lk.wastewise.wastewise',
        tileProvider: tileProvider,
        maxNativeZoom: 19,
        errorTileCallback: (_, _, _) => onTileError?.call(),
      ),
      MarkerLayer(markers: markers),
      Align(
        alignment: Alignment.bottomRight,
        child: ColoredBox(
          color: Colors.white,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 250),
            child: TextButton(
              style: TextButton.styleFrom(
                minimumSize: const Size(0, 32),
                padding: const EdgeInsets.all(5),
              ),
              onPressed: () => launchUrl(
                Uri.parse('https://www.openstreetmap.org/copyright'),
                mode: LaunchMode.externalApplication,
              ),
              child: const Text(
                '© OpenStreetMap contributors',
                textAlign: TextAlign.right,
                style: TextStyle(fontSize: 11, color: Colors.black87),
              ),
            ),
          ),
        ),
      ),
    ],
  );
}

Marker homeMarker(
  LatLng point, {
  VoidCallback? onTap,
  String label = 'Home location',
  bool selected = false,
}) => Marker(
  point: point,
  width: 48,
  height: 48,
  alignment: Alignment.topCenter,
  child: IconButton(
    tooltip: label,
    onPressed: onTap,
    icon: Icon(
      Icons.location_on,
      size: selected ? 46 : 38,
      color: selected ? const Color(0xFF154C3A) : const Color(0xFFAD432D),
    ),
  ),
);
