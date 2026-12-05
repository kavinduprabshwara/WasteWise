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
    this.roadLine = const [],
    this.otherRoadLines = const [],
    this.coverage,
  });
  final MapController controller;
  final List<LatLng> points;
  final List<Marker> markers;
  final ValueChanged<LatLng>? onTap;
  final VoidCallback? onReady, onGesture, onTileError;
  final TileProvider? tileProvider;
  final List<LatLng> roadLine;
  final List<List<LatLng>> otherRoadLines;
  final CircleMarker? coverage;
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
      if (coverage != null) CircleLayer(circles: [coverage!]),
      if (roadLine.length > 1 || otherRoadLines.isNotEmpty)
        PolylineLayer(
          polylines: [
            for (final line in otherRoadLines)
              Polyline(
                points: line,
                color: const Color(0xFF8145A9),
                strokeWidth: 4,
                borderColor: Colors.white,
                borderStrokeWidth: 2,
              ),
            if (roadLine.length > 1)
              Polyline(
                points: roadLine,
                color: const Color(0xFF1967D2),
                strokeWidth: 5,
                borderColor: Colors.white,
                borderStrokeWidth: 2,
              ),
          ],
        ),
      MarkerLayer(markers: markers),
      Align(
        alignment: Alignment.topRight,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Material(
            color: Theme.of(context).colorScheme.surface,
            elevation: 3,
            borderRadius: BorderRadius.circular(14),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  key: const Key('map-zoom-in'),
                  tooltip: 'Zoom in',
                  onPressed: () => controller.move(
                    controller.camera.center,
                    (controller.camera.zoom + 1).clamp(3, 19).toDouble(),
                  ),
                  icon: const Icon(Icons.add),
                ),
                IconButton(
                  key: const Key('map-zoom-out'),
                  tooltip: 'Zoom out',
                  onPressed: () => controller.move(
                    controller.camera.center,
                    (controller.camera.zoom - 1).clamp(3, 19).toDouble(),
                  ),
                  icon: const Icon(Icons.remove),
                ),
                IconButton(
                  key: const Key('map-nearby-streets'),
                  tooltip: 'Nearby streets',
                  onPressed: () =>
                      controller.move(controller.camera.center, 16),
                  icon: const Icon(Icons.zoom_out_map),
                ),
              ],
            ),
          ),
        ),
      ),
      Align(
        alignment: Alignment.bottomRight,
        child: ColoredBox(
          color: Colors.white,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 250),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextButton(
                  style: TextButton.styleFrom(
                    minimumSize: const Size(0, 32),
                    padding: const EdgeInsets.all(5),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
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
                if (roadLine.isNotEmpty || otherRoadLines.isNotEmpty)
                  Wrap(
                    alignment: WrapAlignment.end,
                    children: [
                      TextButton(
                        style: TextButton.styleFrom(
                          minimumSize: const Size(0, 24),
                          padding: const EdgeInsets.all(4),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: () => launchUrl(
                          Uri.parse('https://project-osrm.org'),
                          mode: LaunchMode.externalApplication,
                        ),
                        child: const Text(
                          'Routing: OSRM',
                          style: TextStyle(fontSize: 10, color: Colors.black87),
                        ),
                      ),
                      TextButton(
                        style: TextButton.styleFrom(
                          minimumSize: const Size(0, 24),
                          padding: const EdgeInsets.all(4),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: () => launchUrl(
                          Uri.parse('https://www.openstreetmap.org/fixthemap'),
                          mode: LaunchMode.externalApplication,
                        ),
                        child: const Text(
                          'Report map issue',
                          style: TextStyle(fontSize: 10, color: Colors.black87),
                        ),
                      ),
                    ],
                  ),
              ],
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
  int? stopNumber,
}) => Marker(
  point: point,
  width: 48,
  height: 48,
  alignment: Alignment.topCenter,
  child: IconButton(
    tooltip: label,
    onPressed: onTap,
    icon: Stack(
      alignment: Alignment.center,
      children: [
        Icon(
          Icons.location_on,
          size: selected ? 46 : 38,
          color: selected ? const Color(0xFF154C3A) : const Color(0xFFAD432D),
        ),
        if (stopNumber != null)
          Positioned(
            top: selected ? 6 : 3,
            child: Text(
              '$stopNumber',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
      ],
    ),
  ),
);
