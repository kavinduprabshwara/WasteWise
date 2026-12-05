import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import '../models/collection.dart';
import '../preferences.dart';
import '../services/google_maps_launcher.dart';
import '../services/pickup_navigation.dart';
import 'cloud_widgets.dart';

class StartRouteButton extends StatefulWidget {
  const StartRouteButton({
    super.key,
    required this.user,
    required this.requests,
    this.tripId,
    this.origin,
    this.launcher = const GoogleMapsLauncher(),
  });
  final UserProfile user;
  final List<CollectionRequest> requests;
  final String? tripId;
  final LatLng? origin;
  final GoogleMapsLauncher launcher;

  @override
  State<StartRouteButton> createState() => _StartRouteButtonState();
}

class _StartRouteButtonState extends State<StartRouteButton> {
  bool busy = false;

  Future<void> start() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      var stops = pendingRouteStops(
        widget.user,
        widget.requests,
        tripId: widget.tripId,
      );
      if (stops.isEmpty) {
        throw const WorkflowFailure(
          'No assigned pickups are awaiting collection.',
        );
      }
      final trips = routeTrips(stops).values.toList();
      if (trips.length > 1) {
        final chosen = await showDialog<List<CollectionRequest>>(
          context: context,
          builder: (ctx) => SimpleDialog(
            title: const Text('Choose a trip'),
            children: [
              for (final trip in trips)
                SimpleDialogOption(
                  onPressed: () => Navigator.pop(ctx, trip),
                  child: Text(
                    '${titleCase(trip.first.area)} · ${dateLabel(trip.first.confirmedDate)}\n${trip.length} awaiting pickup',
                  ),
                ),
            ],
          ),
        );
        if (chosen == null || !mounted) return;
        stops = chosen;
      }
      final missing = stops
          .where((r) => pickupPoint(r.latitude, r.longitude) == null)
          .length;
      if (missing > 0) {
        if (!mounted) return;
        final accepted = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Check pickup addresses'),
            content: Text(
              '$missing pickups have no saved home pin. Google Maps will use their addresses. Check these locations before travelling.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Use addresses'),
              ),
            ],
          ),
        );
        if (accepted != true || !mounted) return;
      }
      final native = await widget.launcher.hasNativeMaps();
      if (!mounted) return;
      await openStops(stops, native: native);
    } catch (error) {
      if (mounted) showFailure(context, error);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> openStops(
    List<CollectionRequest> stops, {
    required bool native,
  }) async {
    final limit = native ? 9 : 4;
    final base =
        widget.origin ??
        (widget.user.role == UserRole.collector
            ? PreferencesScope.maybeOf(context)?.collectorBase(widget.user.id)
            : null);
    final groups = navigationGroups(stops, maxStops: limit, origin: base);
    Future<bool> launch(List<CollectionRequest> part) {
      final uri = pickupDirections(
        part,
        maxStops: limit,
        origin: identical(part, groups.first) ? base : null,
      );
      return native
          ? widget.launcher.openNative(uri)
          : widget.launcher.openBrowser(uri);
    }

    if (groups.length == 1) {
      final opened = await launch(groups.single);
      if (!opened && mounted) {
        if (native) {
          await openStops(stops, native: false);
        } else {
          throw const WorkflowFailure(
            'Unable to open Google Maps. Check that a map app or browser is available.',
          );
        }
      }
      return;
    }
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => _RouteParts(
        groups: groups,
        native: native,
        launch: launch,
        onNativeFailure: () async {
          Navigator.pop(ctx);
          if (mounted) await openStops(stops, native: false);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) => FilledButton.icon(
    onPressed:
        busy ||
            pendingRouteStops(
              widget.user,
              widget.requests,
              tripId: widget.tripId,
            ).isEmpty
        ? null
        : start,
    icon: const Icon(Icons.navigation_outlined),
    label: Text(busy ? 'Opening route…' : 'Start route'),
  );
}

class _RouteParts extends StatefulWidget {
  const _RouteParts({
    required this.groups,
    required this.native,
    required this.launch,
    required this.onNativeFailure,
  });
  final List<List<CollectionRequest>> groups;
  final bool native;
  final Future<bool> Function(List<CollectionRequest>) launch;
  final Future<void> Function() onNativeFailure;
  @override
  State<_RouteParts> createState() => _RoutePartsState();
}

class _RoutePartsState extends State<_RouteParts> {
  int? opened;
  bool busy = false;
  Future<void> launch(int index) async {
    setState(() => busy = true);
    try {
      final success = await widget.launch(widget.groups[index]);
      if (!mounted) return;
      if (!success) {
        if (widget.native) {
          await widget.onNativeFailure();
        } else {
          throw const WorkflowFailure('Unable to open Google Maps. Try again.');
        }
      } else {
        setState(() => opened = index);
      }
    } catch (error) {
      if (mounted) showFailure(context, error);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final offsets = <int>[0];
    for (final part in widget.groups) {
      offsets.add(offsets.last + part.length);
    }
    return AlertDialog(
      title: const Text('Route parts'),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${widget.groups.expand((g) => g).length} pickups are included. Google Maps has a stop limit, so open each part in order. Return here after each part. Routes start from your current location.',
              ),
              const SizedBox(height: 12),
              for (var i = 0; i < widget.groups.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: OutlinedButton.icon(
                    onPressed: busy ? null : () => launch(i),
                    icon: Icon(opened == i ? Icons.open_in_new : Icons.route),
                    label: Text(
                      'Part ${i + 1} · stops ${offsets[i] + 1}–${offsets[i + 1]}${opened == i ? ' · Opened' : ''}',
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: busy ? null : () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    );
  }
}
