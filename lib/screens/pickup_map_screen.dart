import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import '../data/collection_repository.dart';
import '../models/collection.dart';
import '../services/device_location.dart';
import '../services/road_routes.dart';
import '../services/route_preview.dart';
import '../services/pickup_navigation.dart';
import '../widgets/cloud_widgets.dart';
import '../widgets/pickup_map.dart';
import 'collection_detail_screen.dart';

class PickupMapScreen extends StatefulWidget {
  const PickupMapScreen({
    super.key,
    required this.repository,
    required this.user,
    this.tripId,
    this.title = 'Pickup map',
    this.location = const DeviceLocation(),
    this.tileProvider,
    this.routeService,
  });
  final CollectionRepository repository;
  final UserProfile user;
  final String? tripId;
  final String title;
  final DeviceLocation location;
  final TileProvider? tileProvider;
  final RoadRouteService? routeService;
  @override
  State<PickupMapScreen> createState() => _PickupMapScreenState();
}

class _PickupMapScreenState extends State<PickupMapScreen>
    with WidgetsBindingObserver {
  final controller = MapController();
  late final road = RoutePreview(widget.routeService ?? RoadRouteService());
  List<LatLng?> routeStops = [];
  late final requests = widget.repository.watchRequests(widget.user);
  StreamSubscription<Position>? gps;
  Position? position;
  String? selectedId, locationError;
  bool locating = false,
      tracking = false,
      follow = false,
      ready = false,
      tileError = false;
  int group = 0;
  int locationGeneration = 0;
  bool foreground = true, trackingRequested = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    road.addListener(routeChanged);
  }

  void routeChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    gps?.cancel();
    road.removeListener(routeChanged);
    road.dispose();
    controller.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    foreground = state == AppLifecycleState.resumed;
    if (!foreground) {
      road.pause();
      locationGeneration++;
      gps?.cancel();
      gps = null;
      if (mounted) {
        setState(() {
          locating = false;
          tracking = false;
        });
      }
    } else if (trackingRequested) {
      startGps();
    }
  }

  void updatePosition(Position value) {
    if (!mounted || !foreground) return;
    setState(() {
      position = value;
      locationError = null;
    });
    if (ready && follow) {
      controller.move(
        LatLng(value.latitude, value.longitude),
        controller.camera.zoom < 15 ? 16 : controller.camera.zoom,
      );
    }
  }

  Future<void> startGps() async {
    if (locating || !foreground) return;
    trackingRequested = true;
    final generation = ++locationGeneration;
    setState(() {
      locating = true;
      locationError = null;
    });
    try {
      final current = await widget.location.current();
      if (!mounted || !foreground || generation != locationGeneration) return;
      setState(() {
        tracking = true;
        follow = true;
      });
      updatePosition(current);
      await gps?.cancel();
      if (!mounted || !foreground || generation != locationGeneration) return;
      gps = widget.location.changes().listen(
        updatePosition,
        onError: (Object error) {
          if (mounted) {
            setState(() {
              locationError =
                  'Location updates stopped. Tap My location to retry.';
              tracking = false;
            });
          }
        },
      );
    } catch (error) {
      if (mounted) {
        setState(() {
          locationError = workflowError(error);
          tracking = false;
        });
      }
    } finally {
      if (mounted && generation == locationGeneration) {
        setState(() => locating = false);
      }
    }
  }

  Future<void> navigate(List<CollectionRequest> stops) async {
    try {
      if (!await launchUrl(
        pickupDirections(stops),
        mode: LaunchMode.externalApplication,
      )) {
        throw const WorkflowFailure(
          'Unable to open Google Maps navigation on this device.',
        );
      }
    } catch (error) {
      if (mounted) showFailure(context, error);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.title, maxLines: 1, overflow: TextOverflow.ellipsis),
    ),
    body: StreamBuilder<List<CollectionRequest>>(
      stream: requests,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text(workflowError(snapshot.error!)));
        }
        if (!snapshot.hasData) return const LoadingView();
        final all =
            snapshot.data!
                .where(
                  (r) =>
                      (widget.tripId == null || r.tripId == widget.tripId) &&
                      (widget.user.role != UserRole.collector ||
                          r.collectorId == widget.user.id),
                )
                .toList()
              ..sort((a, b) => a.reference.compareTo(b.reference));
        final located = all
            .where((r) => pickupPoint(r.latitude, r.longitude) != null)
            .toList();
        final scheduled = all.where((r) => r.status == 'scheduled').toList();
        final groups = navigationGroups(scheduled);
        final activeGroup = groups.isEmpty
            ? 0
            : group.clamp(0, groups.length - 1);
        final selected = all.where((r) => r.id == selectedId).firstOrNull;
        final points = located
            .map((r) => pickupPoint(r.latitude, r.longitude)!)
            .toList();
        final selectedStops = selected != null
            ? [selected]
            : groups.isEmpty
            ? <CollectionRequest>[]
            : groups[activeGroup];
        routeStops = selectedStops
            .map((r) => pickupPoint(r.latitude, r.longitude))
            .toList();
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && foreground) {
            road.update(
              tracking && position != null
                  ? LatLng(position!.latitude, position!.longitude)
                  : null,
              routeStops,
            );
          }
        });
        return SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      '${located.length} home pins · ${scheduled.length} awaiting pickup',
                    ),
                    if (located.length < all.length)
                      Text(
                        '${all.length - located.length} pickups have no saved pin. Directions use their address; confirm it before travelling.',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                          fontSize: 12,
                        ),
                      ),
                    if (position != null)
                      Text(
                        '${tracking ? 'Live GPS' : 'Last GPS position'} · accuracy about ${position!.accuracy.round()} m',
                        style: const TextStyle(fontSize: 12),
                      ),
                    if (locationError != null)
                      Text(
                        locationError!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                          fontSize: 12,
                        ),
                      ),
                    if (tileError)
                      const Text(
                        'Map tiles could not load. Check internet or reopen the map. Google Maps navigation is still available.',
                        style: TextStyle(fontSize: 12),
                      ),
                    Wrap(
                      spacing: 8,
                      children: [
                        TextButton.icon(
                          onPressed: locating ? null : startGps,
                          icon: const Icon(Icons.my_location),
                          label: Text(locating ? 'Locating…' : 'My location'),
                        ),
                        TextButton.icon(
                          onPressed: points.isEmpty || !ready
                              ? null
                              : () {
                                  setState(() => follow = false);
                                  if (points.length == 1) {
                                    controller.move(points.first, 17);
                                  } else {
                                    controller.fitCamera(
                                      CameraFit.bounds(
                                        bounds: LatLngBounds.fromPoints(points),
                                        padding: const EdgeInsets.all(45),
                                        maxZoom: 17,
                                      ),
                                    );
                                  }
                                },
                          icon: const Icon(Icons.fit_screen),
                          label: const Text('Show all homes'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (routeStops.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  child: Row(
                    children: [
                      if (road.loading)
                        const Padding(
                          padding: EdgeInsets.only(right: 10),
                          child: SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ),
                      Expanded(
                        child: Text(
                          road.loading
                              ? 'Finding driving route…'
                              : road.route != null
                              ? '${(road.route!.metres / 1000).toStringAsFixed(1)} km · approx. ${(road.route!.seconds / 60).ceil()} min${road.route!.offRoadPin ? '\nA pin is off mapped roads; check the final approach.' : ''}'
                              : road.message ?? 'Driving route',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                      if (road.route != null)
                        IconButton(
                          tooltip: 'Show driving route',
                          onPressed: () {
                            setState(() => follow = false);
                            controller.fitCamera(
                              CameraFit.bounds(
                                bounds: LatLngBounds.fromPoints(
                                  road.route!.points,
                                ),
                                padding: const EdgeInsets.all(40),
                                maxZoom: 17,
                              ),
                            );
                          },
                          icon: const Icon(Icons.alt_route),
                        ),
                      if (!road.loading)
                        IconButton(
                          tooltip: 'Refresh driving route',
                          onPressed: () => road.update(
                            tracking && position != null
                                ? LatLng(
                                    position!.latitude,
                                    position!.longitude,
                                  )
                                : null,
                            routeStops,
                            force: true,
                          ),
                          icon: const Icon(Icons.refresh),
                        ),
                    ],
                  ),
                ),
              Expanded(
                child: PickupMap(
                  controller: controller,
                  points: points,
                  tileProvider: widget.tileProvider,
                  roadLine: road.route?.points ?? const [],
                  onReady: () {
                    ready = true;
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted) {
                        setState(() {});
                        if (widget.user.role == UserRole.collector) startGps();
                      }
                    });
                  },
                  onGesture: () {
                    if (follow && mounted) setState(() => follow = false);
                  },
                  onTileError: () {
                    if (!tileError && mounted) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted) setState(() => tileError = true);
                      });
                    }
                  },
                  markers: [
                    for (final request in located)
                      homeMarker(
                        pickupPoint(request.latitude, request.longitude)!,
                        label:
                            '${request.reference}, ${request.residentName}, ${request.statusLabel}',
                        selected: request.id == selectedId,
                        onTap: () => setState(() => selectedId = request.id),
                      ),
                    if (position != null)
                      Marker(
                        point: LatLng(position!.latitude, position!.longitude),
                        width: 32,
                        height: 32,
                        child: const Tooltip(
                          message: 'Your current location',
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.navigation,
                              color: Colors.blue,
                              size: 27,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (groups.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () => navigate(groups[activeGroup]),
                          icon: const Icon(Icons.navigation_outlined),
                          label: Text(
                            'Navigate stops ${activeGroup * 4 + 1}–${activeGroup * 4 + groups[activeGroup].length}',
                          ),
                        ),
                      ),
                      if (groups.length > 1)
                        IconButton(
                          tooltip: 'Next navigation group',
                          onPressed: () => setState(
                            () => group = (activeGroup + 1) % groups.length,
                          ),
                          icon: const Icon(Icons.skip_next),
                        ),
                    ],
                  ),
                ),
              SizedBox(
                height: selected != null ? 170 : 160,
                child: all.isEmpty
                    ? const Center(child: Text('No pickups in this map yet.'))
                    : ListView(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        children: [
                          for (final request
                              in selected == null ? all : [selected])
                            Card(
                              child: ListTile(
                                leading: const Icon(Icons.home_outlined),
                                title: Text(
                                  '${request.reference} · ${request.residentName}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                subtitle: Text(
                                  '${request.address}\n${request.statusLabel}${pickupPoint(request.latitude, request.longitude) == null ? ' · Pin missing' : ''}',
                                  maxLines: 3,
                                ),
                                isThreeLine: true,
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => CollectionDetailScreen(
                                      repository: widget.repository,
                                      user: widget.user,
                                      requestId: request.id,
                                    ),
                                  ),
                                ),
                                trailing: IconButton(
                                  tooltip: 'Directions to this home',
                                  icon: const Icon(Icons.directions),
                                  onPressed: () => navigate([request]),
                                ),
                              ),
                            ),
                          if (selected != null)
                            TextButton(
                              onPressed: () =>
                                  setState(() => selectedId = null),
                              child: const Text('Show all pickups'),
                            ),
                        ],
                      ),
              ),
            ],
          ),
        );
      },
    ),
  );
}
