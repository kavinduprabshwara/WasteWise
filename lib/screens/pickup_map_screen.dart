import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import '../data/collection_repository.dart';
import '../models/collection.dart';
import '../services/device_location.dart';
import '../services/road_routes.dart';
import '../services/route_preview.dart';
import '../services/pickup_navigation.dart';
import '../services/google_maps_launcher.dart';
import '../widgets/start_route_button.dart';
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
  List<LatLng> homePoints = [];
  late final requests = widget.repository.watchRequests(widget.user);
  StreamSubscription<Position>? gps;
  Position? position;
  String? selectedId, locationError;
  bool locating = false,
      tracking = false,
      follow = false,
      ready = false,
      tileError = false;
  String? routeTripKey;
  int locationGeneration = 0;
  bool foreground = true,
      showingDetails = false,
      trackingRequested = false,
      fitNextRoute = true;
  bool get mapVisible => foreground && !showingDetails;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    road.addListener(routeChanged);
  }

  void routeChanged() {
    if (!mounted) return;
    setState(() {});
    if (ready && fitNextRoute && road.route != null) {
      fitNextRoute = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !mapVisible || road.route == null) return;
        follow = false;
        controller.fitCamera(
          CameraFit.bounds(
            bounds: LatLngBounds.fromPoints([
              ...road.route!.points,
              if (widget.tripId == null &&
                  routeTripKey == null &&
                  selectedId == null)
                ...homePoints,
            ]),
            padding: const EdgeInsets.all(48),
            maxZoom: 17,
          ),
        );
      });
    }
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
    syncTracking();
  }

  void syncTracking() {
    if (!mapVisible) {
      road.pause();
      locationGeneration++;
      gps?.cancel();
      gps = null;
      setState(() {
        locating = false;
        tracking = false;
      });
    } else if (trackingRequested) {
      startGps(followLocation: follow);
    }
  }

  Future<void> openPickupDetails(CollectionRequest request) async {
    if (!mapVisible) return;
    showingDetails = true;
    syncTracking();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CollectionDetailScreen(
          repository: widget.repository,
          user: widget.user,
          requestId: request.id,
        ),
      ),
    );
    if (!mounted) return;
    showingDetails = false;
    syncTracking();
  }

  void updatePosition(Position value) {
    if (!mounted || !mapVisible) return;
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

  Future<void> startGps({bool followLocation = true}) async {
    if (locating || !mapVisible) return;
    trackingRequested = true;
    final generation = ++locationGeneration;
    setState(() {
      locating = true;
      locationError = null;
    });
    try {
      final current = await widget.location.current();
      if (!mounted || !mapVisible || generation != locationGeneration) return;
      setState(() {
        tracking = true;
        follow = followLocation;
      });
      updatePosition(current);
      await gps?.cancel();
      if (!mounted || !mapVisible || generation != locationGeneration) return;
      gps = widget.location.changes().listen(
        (value) {
          if (generation == locationGeneration) updatePosition(value);
        },
        onError: (Object error) {
          if (mounted && generation == locationGeneration) {
            setState(() {
              locationError =
                  'Location updates stopped. Tap My location to retry.';
              tracking = false;
            });
          }
        },
      );
    } catch (error) {
      if (mounted && generation == locationGeneration) {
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
      if (!await const GoogleMapsLauncher().open(pickupDirections(stops))) {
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
        final all = pendingRouteStops(
          widget.user,
          snapshot.data!,
          tripId: widget.tripId,
        );
        final located = all
            .where((r) => pickupPoint(r.latitude, r.longitude) != null)
            .toList();
        final trips = routeTrips(all);
        if (!trips.containsKey(routeTripKey)) routeTripKey = null;
        final activeTrip = routeTripKey ?? trips.keys.firstOrNull;
        final tripStops = trips[activeTrip] ?? <CollectionRequest>[];
        final pinnedStops = tripStops
            .where((r) => pickupPoint(r.latitude, r.longitude) != null)
            .toList();
        final selected = all.where((r) => r.id == selectedId).firstOrNull;
        if (selected == null) selectedId = null;
        final points = located
            .map((r) => pickupPoint(r.latitude, r.longitude)!)
            .toList();
        homePoints = points;
        final otherTripPoints = [
          if (selected == null)
            for (final trip in trips.entries)
              if (trip.key != activeTrip)
                trip.value
                    .map((r) => pickupPoint(r.latitude, r.longitude))
                    .whereType<LatLng>()
                    .toList(),
        ];
        final selectedStops = selected != null ? [selected] : pinnedStops;
        routeStops = selectedStops
            .map((r) => pickupPoint(r.latitude, r.longitude))
            .toList();
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && mapVisible) {
            road.update(
              tracking && position != null
                  ? LatLng(position!.latitude, position!.longitude)
                  : null,
              routeStops,
              otherTrips: otherTripPoints,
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
                      '${located.length} home pins · ${all.length} awaiting pickup',
                    ),
                    if (widget.tripId == null && trips.length > 1)
                      DropdownButton<String>(
                        isExpanded: true,
                        value: activeTrip,
                        items: [
                          for (final entry in trips.entries)
                            DropdownMenuItem(
                              value: entry.key,
                              child: Text(
                                '${titleCase(entry.value.first.area)} · ${dateLabel(entry.value.first.confirmedDate)} · ${entry.value.length} stops',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (value) => setState(() {
                          routeTripKey = value;
                          fitNextRoute = true;
                          selectedId = null;
                          follow = false;
                        }),
                      ),
                    if (all.isNotEmpty)
                      Text(
                        selected != null
                            ? 'Selected home route'
                            : 'Trip route · ${pinnedStops.length} pinned homes${pinnedStops.length < tripStops.length ? ' · ${tripStops.length - pinnedStops.length} unpinned pickups excluded from road preview' : ''}',
                        style: const TextStyle(fontSize: 12),
                      ),
                    if (selected == null && trips.length > 1)
                      const Text(
                        'Blue: selected trip · Purple: other trips',
                        style: TextStyle(fontSize: 12),
                      ),
                    if (selected == null && road.otherRoutesUnavailable)
                      const Text(
                        'Some trip routes could not load. Tap refresh to retry.',
                        style: TextStyle(fontSize: 12),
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
                        if (selected != null)
                          TextButton.icon(
                            onPressed: () => setState(() {
                              selectedId = null;
                              fitNextRoute = true;
                              follow = false;
                            }),
                            icon: const Icon(Icons.route),
                            label: const Text('Show trip route'),
                          ),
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
                                  final overview = [
                                    ...points,
                                    if (selected == null) ...[
                                      ...?road.route?.points,
                                      for (final route in road.otherRoutes)
                                        ...route.points,
                                    ],
                                  ];
                                  if (overview.length == 1) {
                                    controller.move(overview.first, 17);
                                  } else {
                                    controller.fitCamera(
                                      CameraFit.bounds(
                                        bounds: LatLngBounds.fromPoints(
                                          overview,
                                        ),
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
              if (routeStops.isNotEmpty ||
                  otherTripPoints.any((points) => points.isNotEmpty))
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
                          road.route != null
                              ? '${(road.route!.metres / 1000).toStringAsFixed(1)} km · approx. ${(road.route!.seconds / 60).ceil()} min${road.route!.offRoadPin ? '\nA pin is off mapped roads; check the final approach.' : ''}'
                              : road.loading
                              ? 'Finding driving route…'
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
                            otherTrips: otherTripPoints,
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
                  otherRoadLines: selected == null && trips.length > 1
                      ? road.otherRoutes.map((route) => route.points).toList()
                      : const [],
                  onReady: () {
                    ready = true;
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted) {
                        setState(() {});
                        if (widget.user.role == UserRole.collector) {
                          startGps(followLocation: false);
                        }
                      }
                    });
                  },
                  onGesture: () {
                    fitNextRoute = false;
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
                        stopNumber:
                            pinnedStops.indexWhere((r) => r.id == request.id) <
                                0
                            ? null
                            : pinnedStops.indexWhere(
                                    (r) => r.id == request.id,
                                  ) +
                                  1,
                        onTap: () => setState(() {
                          selectedId = request.id;
                          fitNextRoute = true;
                        }),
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
              if (tripStops.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    child: StartRouteButton(
                      user: widget.user,
                      requests: tripStops,
                      tripId: widget.tripId,
                    ),
                  ),
                ),
              SizedBox(
                height: selected != null ? 170 : 160,
                child: all.isEmpty
                    ? const Center(
                        child: Text('No pickups awaiting collection.'),
                      )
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
                                  '${request.address}\n${titleCase(request.area)} · ${dateLabel(request.confirmedDate)}${pickupPoint(request.latitude, request.longitude) == null ? ' · Pin missing' : ''}',
                                  maxLines: 3,
                                ),
                                isThreeLine: true,
                                onTap: () => openPickupDetails(request),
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
