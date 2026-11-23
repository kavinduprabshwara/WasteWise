import 'package:flutter/material.dart';
import '../models/collection.dart';
import '../theme.dart';
import 'common.dart';
import 'cloud_widgets.dart';
import 'start_route_button.dart';

class DashboardOverview extends StatelessWidget {
  const DashboardOverview({
    super.key,
    required this.user,
    required this.requests,
    required this.onOpen,
    required this.onFilter,
    required this.onNavigate,
    required this.onNewRequest,
    this.onMap,
  });
  final UserProfile user;
  final List<CollectionRequest> requests;
  final ValueChanged<CollectionRequest> onOpen;
  final ValueChanged<String> onFilter;
  final ValueChanged<String> onNavigate;
  final VoidCallback onNewRequest;
  final VoidCallback? onMap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final statuses = switch (user.role) {
      UserRole.collector => ['scheduled', 'missed', 'collected'],
      UserRole.centre => ['collected', 'received'],
      _ => ['requested', 'scheduled', 'missed', 'collected', 'received'],
    };
    final priorities = switch (user.role) {
      UserRole.coordinator => ['missed', 'requested', 'collected'],
      UserRole.collector => ['scheduled'],
      UserRole.centre => ['collected'],
      UserRole.resident => ['missed', 'scheduled', 'requested', 'collected'],
    };
    final next = requests.where((r) => priorities.contains(r.status)).toList()
      ..sort((a, b) {
        final priority = priorities
            .indexOf(a.status)
            .compareTo(priorities.indexOf(b.status));
        if (priority != 0) return priority;
        if (user.role == UserRole.collector) {
          return (a.confirmedDate ?? DateTime(2100)).compareTo(
            b.confirmedDate ?? DateTime(2100),
          );
        }
        return (b.updatedAt ?? DateTime(2000)).compareTo(
          a.updatedAt ?? DateTime(2000),
        );
      });
    final (description, queueTitle, queueHint, empty) = switch (user.role) {
      UserRole.resident => (
        'Request a pickup and follow it all the way to the recycling centre.',
        'Your active pickups',
        'Open a pickup to see its date, progress and collection history.',
        'No active pickups. Send a request when your sorted materials are ready.',
      ),
      UserRole.coordinator => (
        'Review requests, group them by area and assign a collector.',
        'Needs your attention',
        'Reschedule missed pickups, review new requests or record centre receipts.',
        'No requests need scheduling or a centre receipt right now.',
      ),
      UserRole.collector => (
        'Your assigned pickups, with confirmed dates and saved locations.',
        'Next assigned pickups',
        'Open a pickup for directions, then record Collected or Missed.',
        'No pickups are awaiting collection. New assignments will appear here.',
      ),
      UserRole.centre => (
        'Confirm arriving materials and record their measured weights.',
        'Awaiting centre receipt',
        'Open a collected pickup and enter the measured kilograms once.',
        'No collected pickups are waiting for a centre receipt.',
      ),
    };
    return PageBody(
      children: [
        Text(
          user.role.label.toUpperCase(),
          style: TextStyle(
            color: scheme.onSurfaceVariant,
            fontSize: 12,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 10),
        SectionTitle('Hello, ${user.name}.', subtitle: description),
        if (user.role == UserRole.resident) ...[
          Surface(
            color: Palette.forest,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Sorted at home.\nReady for pickup.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Plastic, paper and cardboard. Your preferred date stays a preference until a trip and collector are confirmed.',
                  style: TextStyle(color: Colors.white, height: 1.6),
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  key: const Key('connected-request'),
                  style: FilledButton.styleFrom(
                    backgroundColor: Palette.mint,
                    foregroundColor: Palette.forest,
                  ),
                  onPressed: onNewRequest,
                  icon: const Icon(Icons.add),
                  label: const Text('Request pickup'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
        ],
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            if (user.role == UserRole.resident)
              _shortcut(
                'Track my pickups',
                Icons.recycling_rounded,
                () => onFilter('all'),
              ),
            if (user.role == UserRole.coordinator) ...[
              _shortcut(
                'Review new requests',
                Icons.inbox_outlined,
                () => onFilter('requested'),
              ),
              _shortcut(
                'Reschedule missed',
                Icons.event_repeat_outlined,
                () => onFilter('missed'),
              ),
              _shortcut(
                'Plan area trips',
                Icons.route_outlined,
                () => onNavigate('Trips'),
              ),
              _shortcut(
                'Manage staff',
                Icons.people_outline,
                () => onNavigate('Team'),
              ),
            ],
            if (user.role == UserRole.collector) ...[
              StartRouteButton(user: user, requests: requests),
              if (onMap != null)
                _shortcut('Open pickup map', Icons.map_outlined, onMap!),
              _shortcut(
                'Awaiting pickup',
                Icons.local_shipping_outlined,
                () => onFilter('scheduled'),
              ),
              _shortcut(
                'My trips',
                Icons.route_outlined,
                () => onNavigate('Trips'),
              ),
            ],
            if (user.role == UserRole.centre) ...[
              _shortcut(
                'Record receipts',
                Icons.receipt_long_outlined,
                () => onFilter('collected'),
              ),
              _shortcut(
                'View reports',
                Icons.bar_chart_rounded,
                () => onNavigate('Reports'),
              ),
            ],
          ],
        ),
        const SizedBox(height: 24),
        LayoutBuilder(
          builder: (_, size) {
            final columns = size.maxWidth < 560 ? 2 : statuses.length;
            final width = (size.maxWidth - (columns - 1) * 12) / columns;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final status in statuses)
                  SizedBox(
                    width: width,
                    child: OutlinedButton(
                      key: Key('dashboard-status-$status'),
                      style: OutlinedButton.styleFrom(
                        alignment: Alignment.centerLeft,
                        padding: const EdgeInsets.all(16),
                        backgroundColor: scheme.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        side: BorderSide(color: Theme.of(context).dividerColor),
                      ),
                      onPressed: () => onFilter(status),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${requests.where((r) => r.status == status).length}',
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              color: scheme.onSurface,
                            ),
                          ),
                          Text(
                            titleCase(status),
                            style: TextStyle(color: scheme.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 28),
        SectionTitle(queueTitle, subtitle: queueHint),
        if (next.isEmpty) Surface(child: Text(empty)),
        for (final request in next.take(3))
          CollectionCard(request: request, onTap: () => onOpen(request)),
        if (next.length > 3)
          TextButton(
            onPressed: () => onFilter('all'),
            child: const Text('View all requests'),
          ),
        const SizedBox(height: 20),
        Text(
          'Academic project for one sample service area. Physical collection operations require an operating collection partner.',
          style: TextStyle(
            fontSize: 12,
            height: 1.5,
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _shortcut(String label, IconData icon, VoidCallback onTap) =>
      OutlinedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 20),
        label: Text(label),
      );
}
