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
    final theme = Theme.of(context);
    final counts = <String, int>{};
    for (final request in requests) {
      counts.update(request.status, (value) => value + 1, ifAbsent: () => 1);
    }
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
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    return PageBody(
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: reducedMotion
              ? Duration.zero
              : const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          builder: (context, value, child) => Opacity(
            opacity: value,
            child: Transform.translate(
              offset: Offset(0, 8 * (1 - value)),
              child: child,
            ),
          ),
          child: _DashboardHero(
            user: user,
            description: description,
            onNewRequest: onNewRequest,
          ),
        ),
        const SizedBox(height: 20),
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
            final columns = size.maxWidth < 620 ? 2 : statuses.length;
            final width = (size.maxWidth - (columns - 1) * 12) / columns;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final (index, status) in statuses.indexed)
                  SizedBox(
                    width:
                        columns == 2 &&
                            statuses.length.isOdd &&
                            index == statuses.length - 1
                        ? size.maxWidth
                        : width,
                    child: _StatusTile(
                      key: Key('dashboard-status-$status'),
                      status: status,
                      count: counts[status] ?? 0,
                      onTap: () => onFilter(status),
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 28),
        SectionTitle(queueTitle, subtitle: queueHint),
        if (next.isEmpty)
          Surface(
            child: Row(
              children: [
                Icon(Icons.inbox_outlined, color: theme.colorScheme.primary),
                const SizedBox(width: 14),
                Expanded(child: Text(empty)),
              ],
            ),
          ),
        if (next.isNotEmpty)
          LayoutBuilder(
            builder: (context, constraints) {
              final visible = next.take(3).toList();
              final columns = constraints.maxWidth >= 860 ? visible.length : 1;
              final width =
                  (constraints.maxWidth - (columns - 1) * 12) / columns;
              return Wrap(
                spacing: 12,
                children: [
                  for (final request in visible)
                    SizedBox(
                      width: width,
                      child: CollectionCard(
                        request: request,
                        onTap: () => onOpen(request),
                      ),
                    ),
                ],
              );
            },
          ),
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
            color: theme.colorScheme.onSurfaceVariant,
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
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 50),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      );
}

class _DashboardHero extends StatelessWidget {
  const _DashboardHero({
    required this.user,
    required this.description,
    required this.onNewRequest,
  });

  final UserProfile user;
  final String description;
  final VoidCallback onNewRequest;

  @override
  Widget build(BuildContext context) {
    final resident = user.role == UserRole.resident;
    final (background, end, accent, icon) = switch (user.role) {
      UserRole.resident => (
        const Color(0xFF10372B),
        Palette.forest,
        const Color(0xFFD7F0B3),
        Icons.eco_outlined,
      ),
      UserRole.coordinator => (
        const Color(0xFF183044),
        const Color(0xFF244C60),
        const Color(0xFFACE7E9),
        Icons.calendar_month_outlined,
      ),
      UserRole.collector => (
        const Color(0xFF17382E),
        const Color(0xFF2B5342),
        const Color(0xFFD1F2B9),
        Icons.route_outlined,
      ),
      UserRole.centre => (
        const Color(0xFF3C302B),
        const Color(0xFF63493A),
        const Color(0xFFFFD7A1),
        Icons.inventory_2_outlined,
      ),
    };
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final compact = width < 370;
        final padding = width < 600 ? 20.0 : 30.0;
        final photoWidth = resident && !compact ? width * 0.41 : 0.0;
        final illustrationWidth = !resident && width >= 500 ? 168.0 : 0.0;
        final photo = Image.asset(
          'assets/dashboard/resident-recycling.webp',
          fit: BoxFit.cover,
          alignment: const Alignment(0, 0.50),
          excludeFromSemantics: true,
        );
        return ClipRRect(
          borderRadius: BorderRadius.circular(26),
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [background, end]),
            ),
            child: Stack(
              children: [
                if (photoWidth > 0)
                  Positioned.fill(left: width - photoWidth, child: photo),
                if (!resident)
                  Positioned(
                    right: illustrationWidth > 0 ? padding : -40,
                    top: -28,
                    bottom: -28,
                    width: 184,
                    child: ExcludeSemantics(
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          for (final diameter in [184.0, 146.0, 108.0])
                            Container(
                              width: diameter,
                              height: diameter,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: accent.withValues(alpha: 0.19),
                                ),
                              ),
                            ),
                          Icon(
                            icon,
                            color: accent.withValues(
                              alpha: illustrationWidth > 0 ? 0.65 : 0.2,
                            ),
                            size: 66,
                          ),
                        ],
                      ),
                    ),
                  ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        padding,
                        padding,
                        padding + photoWidth + illustrationWidth,
                        padding,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(icon, color: accent, size: 17),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  user.role.label.toUpperCase(),
                                  style: TextStyle(
                                    color: accent,
                                    letterSpacing: 1.7,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'Hello, ${user.name}.',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: width < 600 ? 28 : 38,
                              height: 1.08,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.8,
                            ),
                          ),
                          if (!resident) ...[
                            const SizedBox(height: 10),
                            Text(
                              description,
                              style: const TextStyle(
                                color: Color(0xFFE5EEE8),
                                height: 1.45,
                              ),
                            ),
                          ],
                          if (resident) ...[
                            const SizedBox(height: 16),
                            Text(
                              'Sorted at home. Ready for pickup.',
                              style: TextStyle(
                                color: accent,
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Plastic, paper and cardboard. Your preferred date stays a preference until a trip and collector are confirmed.',
                              style: TextStyle(
                                color: Color(0xFFE5EEE8),
                                height: 1.45,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 18),
                            FilledButton.icon(
                              key: const Key('connected-request'),
                              onPressed: onNewRequest,
                              style: FilledButton.styleFrom(
                                foregroundColor: Palette.forest,
                                backgroundColor: accent,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                              ),
                              icon: const Icon(Icons.add),
                              label: const Text('Request pickup'),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (resident && compact)
                      SizedBox(height: 124, child: photo),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _StatusTile extends StatelessWidget {
  const _StatusTile({
    super.key,
    required this.status,
    required this.count,
    required this.onTap,
  });

  final String status;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final (icon, tone) = switch (status) {
      'requested' => (Icons.inbox_outlined, const Color(0xFF536873)),
      'scheduled' => (Icons.event_outlined, const Color(0xFF285D79)),
      'missed' => (Icons.event_busy_outlined, const Color(0xFF964D2B)),
      'collected' => (Icons.local_shipping_outlined, const Color(0xFF46643B)),
      _ => (Icons.receipt_long_outlined, const Color(0xFF28624C)),
    };
    final dark = theme.brightness == Brightness.dark;
    final tint = dark ? Color.lerp(tone, Colors.white, 0.62)! : tone;
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.all(14),
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        side: BorderSide(color: theme.dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  '$count',
                  style: const TextStyle(
                    fontSize: 26,
                    height: 1.1,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: tint.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Icon(icon, size: 17, color: tint),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            titleCase(status),
            style: TextStyle(
              color: scheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
