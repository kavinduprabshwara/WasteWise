import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import '../data/collection_repository.dart';
import '../models/collection.dart';
import '../preferences.dart';
import '../services/device_location.dart';
import '../services/road_routes.dart';
import '../services/route_preview.dart';
import '../services/pickup_navigation.dart';
import '../services/google_maps_launcher.dart';
import '../widgets/start_route_button.dart';
import '../widgets/cloud_widgets.dart';
import '../widgets/pickup_map.dart';
import 'collection_detail_screen.dart';
import 'location_picker_screen.dart';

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
  final fallbackPreferences = AppPreferences();
  late final road = RoutePreview(widget.routeService ?? RoadRouteService());
  List<LatLng?> routeStops = [];
  List<LatLng> homePoints = [];
  late var requests = widget.repository.watchRequests(widget.user);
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
      fitNextRoute = true,
      choosingBase = false,
      refreshBase = false;
  int radiusKm = 10;
  AppPreferences get preferences =>
      PreferencesScope.maybeOf(context) ?? fallbackPreferences;
  LatLng? get base => widget.user.role == UserRole.collector
      ? preferences.collectorBase(widget.user.id)
      : null;
  LatLng? get routeOrigin =>
      base ??
      (tracking && position != null
          ? LatLng(position!.latitude, position!.longitude)
          : null);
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
    fallbackPreferences.dispose();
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

  Future<void> chooseBase() async {
    if (!mapVisible || choosingBase) return;
    final settings = preferences;
    final initial = base;
    setState(() => choosingBase = true);
    showingDetails = true;
    syncTracking();
    try {
      final point = await Navigator.of(context).push<LatLng>(
        MaterialPageRoute(
          builder: (_) => LocationPickerScreen(
            initial: initial,
            forCollectorBase: true,
            location: widget.location,
            tileProvider: widget.tileProvider,
          ),
        ),
      );
      if (!mounted || point == null) return;
      await settings.setCollectorBase(widget.user.id, point);
      if (!mounted) return;
      setState(() {
        if (radiusKm == 0) radiusKm = 10;
        refreshBase = true;
        fitNextRoute = true;
        follow = false;
        selectedId = null;
      });
      if (ready) controller.move(point, 11);
    } catch (error) {
      if (mounted) showFailure(context, error);
    } finally {
      if (mounted) {
        setState(() {
          choosingBase = false;
          showingDetails = false;
        });
        syncTracking();
      }
    }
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
      actions: [
        if (widget.user.role == UserRole.collector)
          IconButton(
            tooltip: base == null
                ? 'Choose collector base'
                : 'Change collector base',
            onPressed: choosingBase ? null : chooseBase,
            icon: const Icon(Icons.flag_outlined),
          ),
      ],
    ),
    body: StreamBuilder<List<CollectionRequest>>(
      stream: requests,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return RetryView(
            error: snapshot.error!,
            onRetry: () => setState(
              () => requests = widget.repository.watchRequests(widget.user),
            ),
          );
        }
        if (!snapshot.hasData) return const LoadingView();
        final pending = pendingRouteStops(
          widget.user,
          snapshot.data!,
          tripId: widget.tripId,
        );
        final collectorBase = base;
        final nearbyOnly = collectorBase != null && radiusKm > 0;
        final radiusMetres = radiusKm * 1000.0;
        final all = nearbyOnly
            ? pending.where((request) {
                final point = pickupPoint(request.latitude, request.longitude);
                return point != null &&
                    const Distance().as(
                          LengthUnit.Meter,
                          collectorBase,
                          point,
                        ) <=
                        radiusMetres;
              }).toList()
            : pending;
        final located = all
            .where((r) => pickupPoint(r.latitude, r.longitude) != null)
            .toList();
        final trips = routeTrips(all);
        if (!trips.containsKey(routeTripKey)) routeTripKey = null;
        final activeTrip = routeTripKey ?? trips.keys.firstOrNull;
        final tripStops = trips[activeTrip] ?? <CollectionRequest>[];
        final fullTrip = !nearbyOnly
            ? tripStops
            : routeTrips(pending)[activeTrip] ?? tripStops;
        final pinnedStops = tripStops
            .where((r) => pickupPoint(r.latitude, r.longitude) != null)
            .toList();
        final selected = all.where((r) => r.id == selectedId).firstOrNull;
        if (selected == null) selectedId = null;
        final points = located
            .map((r) => pickupPoint(r.latitude, r.longitude)!)
            .toList();
        homePoints = [
          ?collectorBase,
          ...points,
          if (nearbyOnly)
            for (final bearing in [0.0, 90.0, 180.0, 270.0])
              const Distance().offset(collectorBase, radiusMetres, bearing),
        ];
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
            final force = refreshBase;
            refreshBase = false;
            road.update(
              routeOrigin,
              routeStops,
              otherTrips: otherTripPoints,
              force: force,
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
                    if (collectorBase != null)
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        children: [
                          const Text('From collector base'),
                          DropdownButton<int>(
                            key: const Key('collector-radius'),
                            value: radiusKm,
                            items: const [
                              DropdownMenuItem(value: 10, child: Text('10 km')),
                              DropdownMenuItem(value: 20, child: Text('20 km')),
                              DropdownMenuItem(value: 50, child: Text('50 km')),
                              DropdownMenuItem(
                                value: 0,
                                child: Text('All pickups'),
                              ),
                            ],
                            onChanged: (value) => setState(() {
                              radiusKm = value ?? radiusKm;
                              selectedId = null;
                              fitNextRoute = true;
                              follow = false;
                            }),
                          ),
                        ],
                      ),
                    if (collectorBase != null)
                      Text(
                        'Routes start at your collector base.${nearbyOnly && fullTrip.length > tripStops.length ? ' Start route includes all ${fullTrip.length} stops in this trip.' : ''}',
                        style: const TextStyle(fontSize: 12),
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
                            routeOrigin,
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
                  points: homePoints,
                  coverage: nearbyOnly
                      ? CircleMarker(
                          point: collectorBase,
                          radius: radiusMetres,
                          useRadiusInMeter: true,
                          color: const Color(0x14154C3A),
                          borderColor: const Color(0xAA154C3A),
                          borderStrokeWidth: 2,
                        )
                      : null,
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
                    if (collectorBase != null)
                      Marker(
                        point: collectorBase,
                        width: 36,
                        height: 36,
                        child: const Tooltip(
                          message: 'Collector base',
                          child: CircleAvatar(child: Icon(Icons.flag_rounded)),
                        ),
                      ),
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
                      requests: fullTrip,
                      tripId: widget.tripId,
                      origin: collectorBase,
                    ),
                  ),
                ),
              SizedBox(
                height: selected != null ? 170 : 160,
                child: all.isEmpty
                    ? Center(
                        child: Text(
                          nearbyOnly && pending.isNotEmpty
                              ? 'No pinned pickups within $radiusKm km. Open All pickups to see the rest.'
                              : 'No pickups awaiting collection.',
                        ),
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
