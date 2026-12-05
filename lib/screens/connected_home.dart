import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/collection_repository.dart';
import '../models/collection.dart';
import '../widgets/dashboard_overview.dart';
import '../widgets/start_route_button.dart';
import '../widgets/common.dart';
import '../widgets/cloud_widgets.dart';
import 'cloud_request_screen.dart';
import 'collection_detail_screen.dart';
import 'profile_editor.dart';
import 'settings_screen.dart';
import 'pickup_map_screen.dart';
import 'workflow_dialogs.dart';

class ConnectedHome extends StatefulWidget {
  const ConnectedHome({
    super.key,
    required this.repository,
    required this.user,
    required this.onExit,
  });
  final CollectionRepository repository;
  final UserProfile user;
  final Future<void> Function() onExit;
  @override
  State<ConnectedHome> createState() => _ConnectedHomeState();
}

class _ConnectedHomeState extends State<ConnectedHome> {
  late var requests = widget.repository.watchRequests(widget.user);
  int page = 0;
  String status = 'all';
  final search = TextEditingController();
  String? tripId;
  bool working = false;
  @override
  void initState() {
    super.initState();
    if (widget.user.role == UserRole.coordinator) {
      widget.repository.prepareAutomaticPlanning(widget.user).catchError((
        Object error,
      ) {
        if (mounted) showFailure(context, error);
        return 0;
      });
    }
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  List<String> get tabs => [
    'Overview',
    'Requests',
    if ([UserRole.coordinator, UserRole.collector].contains(widget.user.role))
      'Trips',
    if ([UserRole.coordinator, UserRole.centre].contains(widget.user.role))
      'Reports',
    if (widget.user.role == UserRole.coordinator) 'Team',
  ];
  IconData icon(String label) => switch (label) {
    'Overview' => Icons.grid_view_outlined,
    'Requests' => Icons.recycling_rounded,
    'Trips' => Icons.route_outlined,
    'Reports' => Icons.bar_chart_rounded,
    _ => Icons.people_outline,
  };
  Future<void> action(Future<void> Function() callback) async {
    if (working) return;
    setState(() => working = true);
    FocusManager.instance.primaryFocus?.unfocus();
    try {
      await callback();
    } catch (e) {
      if (mounted) showFailure(context, e);
    } finally {
      if (mounted) setState(() => working = false);
    }
  }

  void detail(CollectionRequest request) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => CollectionDetailScreen(
        repository: widget.repository,
        user: widget.user,
        requestId: request.id,
      ),
    ),
  );
  Future<void> newRequest() async {
    final id = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => CloudRequestScreen(
          repository: widget.repository,
          user: widget.user,
        ),
      ),
    );
    if (!mounted || id == null) return;
    setState(() => page = tabs.indexOf('Requests'));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Pickup request saved. Open its details to see the current status.',
        ),
      ),
    );
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CollectionDetailScreen(
          repository: widget.repository,
          user: widget.user,
          requestId: id,
        ),
      ),
    );
  }

  void showOverview() {
    if (!working && page != 0) {
      FocusManager.instance.primaryFocus?.unfocus();
      setState(() => page = 0);
    }
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, size) {
      final wide = size.maxWidth >= 1000;
      final labels = tabs;
      return PopScope<Object?>(
        canPop: page == 0 && !working,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) showOverview();
        },
        child: Scaffold(
          appBar: AppBar(
            title: const Brand(),
            leading: page == 0 ? null : BackButton(onPressed: showOverview),
            toolbarHeight: 78,
            actions: [
              IconButton(
                tooltip: 'Settings',
                onPressed: working
                    ? null
                    : () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (ctx) => SettingsScreen(
                            onProfile: () => Navigator.of(ctx).push(
                              MaterialPageRoute<void>(
                                builder: (profileContext) => ProfileEditor(
                                  repository: widget.repository,
                                  profile: widget.user,
                                  onSaved: () =>
                                      Navigator.of(profileContext).pop(),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                icon: const Icon(Icons.settings_outlined),
              ),
              IconButton(
                tooltip: 'Sign out',
                onPressed: working ? null : () => action(widget.onExit),
                icon: const Icon(Icons.logout_rounded),
              ),
              const SizedBox(width: 12),
            ],
          ),
          body: Column(
            children: [
              if (working) const LinearProgressIndicator(),
              Expanded(
                child: Row(
                  children: [
                    if (wide)
                      NavigationRail(
                        extended: true,
                        minExtendedWidth: 210,
                        selectedIndex: page,
                        onDestinationSelected: (v) => setState(() => page = v),
                        backgroundColor: Theme.of(
                          context,
                        ).scaffoldBackgroundColor,
                        indicatorColor: Theme.of(
                          context,
                        ).colorScheme.secondaryContainer,
                        destinations: [
                          for (final label in labels)
                            NavigationRailDestination(
                              icon: Icon(icon(label)),
                              label: Text(label),
                            ),
                        ],
                      ),
                    Expanded(
                      child: StreamBuilder<List<CollectionRequest>>(
                        stream: requests,
                        builder: (context, snapshot) {
                          if (snapshot.hasError) {
                            return RetryView(
                              error: snapshot.error!,
                              onRetry: () => setState(
                                () => requests = widget.repository
                                    .watchRequests(widget.user),
                              ),
                            );
                          }
                          if (!snapshot.hasData) return const LoadingView();
                          final all = snapshot.data!;
                          return switch (labels[page]) {
                            'Overview' => overview(all),
                            'Requests' => requestList(all),
                            'Trips' => TripsPanel(
                              repository: widget.repository,
                              user: widget.user,
                              requests: all,
                              onOpen: (id) => setState(() {
                                tripId = id;
                                status = 'all';
                                search.clear();
                                page = labels.indexOf('Requests');
                              }),
                            ),
                            'Reports' => ReportsPanel(requests: all),
                            _ => TeamPanel(
                              repository: widget.repository,
                              user: widget.user,
                            ),
                          };
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          bottomNavigationBar: wide
              ? null
              : NavigationBar(
                  selectedIndex: page,
                  onDestinationSelected: (v) => setState(() => page = v),
                  destinations: [
                    for (final label in labels)
                      NavigationDestination(
                        icon: Icon(icon(label)),
                        label: label,
                      ),
                  ],
                ),
        ),
      );
    },
  );
  Widget overview(List<CollectionRequest> all) => DashboardOverview(
    user: widget.user,
    requests: all,
    onOpen: detail,
    onFilter: (value) => setState(() {
      status = value;
      tripId = null;
      search.clear();
      page = tabs.indexOf('Requests');
    }),
    onNavigate: (label) => setState(() => page = tabs.indexOf(label)),
    onNewRequest: newRequest,
    onMap: () => Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            PickupMapScreen(repository: widget.repository, user: widget.user),
      ),
    ),
  );
  Widget requestList(List<CollectionRequest> all) {
    final query = search.text.trim().toLowerCase();
    final filtered = all
        .where(
          (r) =>
              (status == 'all' || r.status == status) &&
              (tripId == null || r.tripId == tripId) &&
              (query.isEmpty ||
                  '${r.reference} ${r.residentName} ${r.area} ${r.address}'
                      .toLowerCase()
                      .contains(query)),
        )
        .toList();
    final header = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(
          widget.user.role == UserRole.resident
              ? 'My pickups'
              : 'Pickup requests',
          subtitle: 'Search by request, resident, area or address.',
        ),
        if (widget.user.role == UserRole.resident) ...[
          FilledButton.icon(
            onPressed: newRequest,
            icon: const Icon(Icons.add),
            label: const Text('Request pickup'),
          ),
          const SizedBox(height: 20),
        ],
        TextField(
          controller: search,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            labelText: 'Search requests',
            prefixIcon: Icon(Icons.search),
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final value in [
              'all',
              'requested',
              'scheduled',
              'missed',
              'collected',
              'received',
            ])
              ChoiceChip(
                label: Text(titleCase(value)),
                selected: status == value,
                onSelected: (_) => setState(() => status = value),
              ),
          ],
        ),
        if (tripId != null)
          Align(
            alignment: Alignment.centerLeft,
            child: InputChip(
              label: const Text('Selected trip'),
              onDeleted: () => setState(() => tripId = null),
            ),
          ),
        const SizedBox(height: 20),
        Text(
          '${filtered.length} matching requests',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 12),
        if (filtered.isEmpty)
          const Surface(child: Text('No requests match these filters.')),
      ],
    );
    final padding = MediaQuery.sizeOf(context).width < 600 ? 20.0 : 36.0;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1100),
        child: ListView.builder(
          padding: EdgeInsets.all(padding),
          itemCount: filtered.length + 1,
          itemBuilder: (context, index) {
            if (index == 0) return header;
            final request = filtered[index - 1];
            return CollectionCard(
              key: ValueKey(request.id),
              request: request,
              onTap: () => detail(request),
            );
          },
        ),
      ),
    );
  }
}

class TripsPanel extends StatefulWidget {
  const TripsPanel({
    super.key,
    required this.repository,
    required this.user,
    required this.requests,
    required this.onOpen,
  });
  final CollectionRepository repository;
  final UserProfile user;
  final List<CollectionRequest> requests;
  final ValueChanged<String> onOpen;
  @override
  State<TripsPanel> createState() => _TripsPanelState();
}

class _TripsPanelState extends State<TripsPanel> {
  late var trips = widget.repository.watchTrips(widget.user);
  bool busy = false;
  Future<void> refreshAutomaticPlans() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final count = await widget.repository.prepareAutomaticPlanning(
        widget.user,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$count waiting pickups scheduled.')),
        );
      }
    } catch (error) {
      if (mounted) showFailure(context, error);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> create() async {
    setState(() => busy = true);
    try {
      final people = await widget.repository.loadPeople();
      if (!mounted) return;
      await planTrip(
        context,
        widget.repository,
        widget.user,
        people,
        widget.requests.map((r) => r.area).toSet().toList()..sort(),
      );
    } catch (e) {
      if (mounted) showFailure(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PageBody(
    children: [
      const SectionTitle(
        'Area trips',
        subtitle:
            'Requests are grouped automatically by area and date. Staff can also plan trips or change a pickup assignment.',
      ),
      if (widget.user.role == UserRole.coordinator) ...[
        FilledButton.icon(
          onPressed: busy ? null : create,
          icon: const Icon(Icons.add_road),
          label: Text(busy ? 'Loading collectors…' : 'Plan trip'),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: busy ? null : refreshAutomaticPlans,
          icon: const Icon(Icons.refresh),
          label: const Text('Refresh automatic plans'),
        ),
        const SizedBox(height: 20),
      ],
      StreamBuilder<List<PickupTrip>>(
        stream: trips,
        builder: (context, s) {
          if (s.hasError) {
            return RetryView(
              error: s.error!,
              onRetry: () => setState(
                () => trips = widget.repository.watchTrips(widget.user),
              ),
            );
          }
          if (!s.hasData) return const LoadingView();
          if (s.data!.isEmpty) {
            return const Surface(
              child: Text(
                'No trips yet. A coordinator can plan an area trip and assign requests to it.',
              ),
            );
          }
          return Column(
            children: [
              for (final trip in s.data!)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Surface(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          trip.name,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${titleCase(trip.area)} · ${dateLabel(trip.date)}',
                        ),
                        Text('Collector: ${trip.collectorName}'),
                        const SizedBox(height: 8),
                        Text(
                          '${widget.requests.where((r) => r.tripId == trip.id).length} assigned requests · ${widget.requests.where((r) => r.tripId == trip.id && r.status == 'scheduled').length} awaiting pickup',
                        ),
                        if (widget.user.role == UserRole.collector)
                          StartRouteButton(
                            user: widget.user,
                            requests: widget.requests,
                            tripId: trip.id,
                          ),
                        OutlinedButton.icon(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => PickupMapScreen(
                                repository: widget.repository,
                                user: widget.user,
                                tripId: trip.id,
                                title: trip.name,
                              ),
                            ),
                          ),
                          icon: const Icon(Icons.map_outlined),
                          label: const Text('Open trip map'),
                        ),
                        TextButton(
                          onPressed: () => widget.onOpen(trip.id),
                          child: const Text('View pickups'),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    ],
  );
}

class TeamPanel extends StatefulWidget {
  const TeamPanel({super.key, required this.repository, required this.user});
  final CollectionRepository repository;
  final UserProfile user;
  @override
  State<TeamPanel> createState() => _TeamPanelState();
}

class _TeamPanelState extends State<TeamPanel> {
  late var people = widget.repository.watchPeople();
  String search = '';
  String? busy;
  Future<void> change(UserProfile target, UserRole role) async {
    if (busy != null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Change account role?'),
        content: Text(
          'Give ${target.name} (${target.email}) the ${role.label} role?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Change role'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => busy = target.id);
    try {
      await widget.repository.changeRole(target, role);
    } catch (e) {
      if (mounted) showFailure(context, e);
    } finally {
      if (mounted) setState(() => busy = null);
    }
  }

  @override
  Widget build(BuildContext context) => PageBody(
    children: [
      const SectionTitle(
        'Team access',
        subtitle:
            'Create accounts for known staff. Residents register separately; staff dashboards are ready when staff sign in.',
      ),
      FilledButton.icon(
        onPressed: () async {
          try {
            await addStaffAccount(context, widget.repository, widget.user);
          } catch (error) {
            if (context.mounted) showFailure(context, error);
          }
        },
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Add staff account'),
      ),
      const SizedBox(height: 20),
      TextField(
        onChanged: (v) => setState(() => search = v.toLowerCase()),
        decoration: const InputDecoration(
          labelText: 'Search name or email',
          prefixIcon: Icon(Icons.search),
        ),
      ),
      const SizedBox(height: 20),
      StreamBuilder<List<UserProfile>>(
        stream: people,
        builder: (context, s) {
          if (s.hasError) {
            return RetryView(
              error: s.error!,
              onRetry: () =>
                  setState(() => people = widget.repository.watchPeople()),
            );
          }
          if (!s.hasData) return const LoadingView();
          final matches = s.data!
              .where(
                (p) => '${p.name} ${p.email}'.toLowerCase().contains(search),
              )
              .toList();
          return Column(
            children: [
              for (final person in matches)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Surface(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          person.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 18,
                          ),
                        ),
                        Text(person.email),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(child: Text(person.role.label)),
                            if (person.role != UserRole.coordinator &&
                                person.id != widget.user.id)
                              PopupMenuButton<UserRole>(
                                enabled: busy == null,
                                tooltip: 'Change role',
                                onSelected: (role) => change(person, role),
                                itemBuilder: (_) => [
                                  for (final role in [
                                    UserRole.resident,
                                    UserRole.collector,
                                    UserRole.centre,
                                  ])
                                    PopupMenuItem(
                                      value: role,
                                      child: Text(role.label),
                                    ),
                                ],
                              ),
                          ],
                        ),
                        if (busy == person.id) const LinearProgressIndicator(),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    ],
  );
}

class ReportsPanel extends StatefulWidget {
  const ReportsPanel({super.key, required this.requests});
  final List<CollectionRequest> requests;
  @override
  State<ReportsPanel> createState() => _ReportsPanelState();
}

class _ReportsPanelState extends State<ReportsPanel> {
  String month = 'all';
  String monthKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}';
  String csv(String value) {
    var v = value;
    if (RegExp(r'^[=+@\-\t\r]').hasMatch(v)) {
      v = "'$v";
    }
    return '"${v.replaceAll('"', '""')}"';
  }

  @override
  Widget build(BuildContext context) {
    final received = widget.requests
        .where((r) => r.status == 'received' && r.receivedAt != null)
        .toList();
    final months = received.map((r) => monthKey(r.receivedAt!)).toSet().toList()
      ..sort((a, b) => b.compareTo(a));
    final selected = received
        .where((r) => month == 'all' || monthKey(r.receivedAt!) == month)
        .toList();
    final weights = {
      for (final material in ['plastic', 'paper', 'cardboard'])
        material: selected.fold(
          0.0,
          (total, r) => total + (r.weights[material] ?? 0),
        ),
    };
    return PageBody(
      children: [
        const SectionTitle(
          'Collection summary',
          subtitle:
              'Measured weights from confirmed centre receipts. Estimates and unreceived pickups are excluded.',
        ),
        DropdownButtonFormField<String>(
          initialValue: month,
          decoration: const InputDecoration(labelText: 'Receipt month'),
          items: [
            const DropdownMenuItem(value: 'all', child: Text('All time')),
            for (final m in months) DropdownMenuItem(value: m, child: Text(m)),
          ],
          onChanged: (v) => setState(() => month = v!),
        ),
        const SizedBox(height: 20),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final entry in {
              'Received pickups': '${selected.length}',
              'Total kg': weights.values
                  .fold(0.0, (a, b) => a + b)
                  .toStringAsFixed(2),
              ...weights.map(
                (key, value) =>
                    MapEntry('${titleCase(key)} kg', value.toStringAsFixed(2)),
              ),
            }.entries)
              SizedBox(
                width: 170,
                child: Surface(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.value,
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(entry.key),
                    ],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 20),
        OutlinedButton.icon(
          onPressed: selected.isEmpty
              ? null
              : () async {
                  final rows = [
                    'Reference,Receipt date,Area,Plastic kg,Paper kg,Cardboard kg,Total kg',
                    for (final r in selected)
                      [
                        r.reference,
                        dateLabel(r.receivedAt),
                        r.area,
                        '${r.weights['plastic'] ?? 0}',
                        '${r.weights['paper'] ?? 0}',
                        '${r.weights['cardboard'] ?? 0}',
                        r.totalWeight.toStringAsFixed(2),
                      ].map(csv).join(','),
                  ];
                  await Clipboard.setData(
                    ClipboardData(text: rows.join('\r\n')),
                  );
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'CSV report copied. Paste it into a spreadsheet or text file.',
                        ),
                      ),
                    );
                  }
                },
          icon: const Icon(Icons.copy_outlined),
          label: const Text('Copy CSV report'),
        ),
        const SizedBox(height: 20),
        if (selected.isEmpty)
          const Surface(child: Text('No centre receipts in this period.')),
        for (final r in selected)
          Surface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${r.reference} · ${dateLabel(r.receivedAt)}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  '${titleCase(r.area)} · ${r.totalWeight.toStringAsFixed(2)} kg',
                ),
              ],
            ),
          ),
      ],
    );
  }
}
