import 'package:flutter/material.dart';
import 'data/pickup_store.dart';
import 'models/pickup_request.dart';
import 'screens/home_screen.dart';
import 'screens/pickup_detail_screen.dart';
import 'screens/pickups_screen.dart';
import 'screens/request_pickup_screen.dart';
import 'theme.dart';
import 'preferences.dart';
import 'widgets/common.dart';

class WasteWiseApp extends StatelessWidget {
  const WasteWiseApp({super.key, this.store, this.accountEmail, this.onExit});
  final PickupStore? store;
  final String? accountEmail;
  final Future<void> Function()? onExit;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'WasteWise',
    debugShowCheckedModeBanner: false,
    theme: buildTheme(),
    darkTheme: buildTheme(dark: true),
    themeMode: PreferencesScope.modeOf(context),
    home: ResidentExperience(
      store: store,
      accountEmail: accountEmail,
      onExit: onExit,
    ),
  );
}

class ResidentExperience extends StatefulWidget {
  const ResidentExperience({
    super.key,
    this.store,
    this.accountEmail,
    this.onExit,
  });
  final PickupStore? store;
  final String? accountEmail;
  final Future<void> Function()? onExit;
  @override
  State<ResidentExperience> createState() => _ResidentExperienceState();
}

class _ResidentExperienceState extends State<ResidentExperience> {
  late final PickupStore _store = widget.store ?? PickupStore();
  @override
  void dispose() {
    if (widget.store == null) _store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _ResidentShell(
    store: _store,
    accountEmail: widget.accountEmail,
    onExit: widget.onExit,
  );
}

class _ResidentShell extends StatefulWidget {
  const _ResidentShell({required this.store, this.accountEmail, this.onExit});
  final PickupStore store;
  final String? accountEmail;
  final Future<void> Function()? onExit;
  @override
  State<_ResidentShell> createState() => _ResidentShellState();
}

class _ResidentShellState extends State<_ResidentShell> {
  int _page = 0;
  bool _leaving = false;

  Future<void> _exit() async {
    if (_leaving) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _leaving = true);
    try {
      await widget.onExit!();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to sign out. Please try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _leaving = false);
    }
  }

  Future<void> _request([RecyclableMaterial? material]) async {
    final request = await Navigator.of(context).push<PickupRequest>(
      MaterialPageRoute(
        builder: (_) =>
            RequestPickupScreen(store: widget.store, initialMaterial: material),
      ),
    );
    if (!mounted || request == null) return;
    setState(() => _page = 1);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${request.id} created in demo mode.')),
    );
  }

  void _detail(PickupRequest request) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => PickupDetailScreen(request: request),
    ),
  );

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final wide = constraints.maxWidth >= 900;
      return Scaffold(
        appBar: AppBar(
          toolbarHeight: 84,
          titleSpacing: wide ? 32 : 20,
          title: const Brand(),
          actions: [
            if (widget.onExit != null)
              IconButton(
                key: const Key('account-exit'),
                tooltip: widget.accountEmail == null
                    ? 'Back to sign in'
                    : 'Sign out',
                onPressed: _leaving ? null : _exit,
                icon: Icon(
                  widget.accountEmail == null
                      ? Icons.login_rounded
                      : Icons.logout_rounded,
                ),
              ),
            Padding(
              padding: const EdgeInsets.only(right: 20),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: Palette.mint,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  wide ? 'Resident demo' : 'Demo',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
        body: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              color: const Color(0xFFEEF2E8),
              child: Text(
                widget.accountEmail == null
                    ? 'Practice mode - No real pickup is booked. Requests reset when the app restarts.'
                    : 'Signed in as ${widget.accountEmail}. Pickups are practice only; requests reset on sign-out or restart. No real pickup is booked.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Palette.muted,
                  fontSize: 12,
                  height: 1.5,
                ),
              ),
            ),
            Expanded(
              child: Row(
                children: [
                  if (wide) ...[
                    NavigationRail(
                      extended: true,
                      minExtendedWidth: 220,
                      selectedIndex: _page,
                      backgroundColor: Theme.of(
                        context,
                      ).scaffoldBackgroundColor,
                      indicatorColor: Theme.of(
                        context,
                      ).colorScheme.secondaryContainer,
                      onDestinationSelected: (value) =>
                          setState(() => _page = value),
                      groupAlignment: -0.9,
                      destinations: const [
                        NavigationRailDestination(
                          icon: Icon(Icons.grid_view_outlined),
                          selectedIcon: Icon(Icons.grid_view_rounded),
                          label: Text('Overview'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.local_shipping_outlined),
                          selectedIcon: Icon(Icons.local_shipping_rounded),
                          label: Text('My pickups'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.help_outline_rounded),
                          selectedIcon: Icon(Icons.help_rounded),
                          label: Text('How it works'),
                        ),
                      ],
                    ),
                    const VerticalDivider(width: 1),
                  ],
                  Expanded(
                    child: ListenableBuilder(
                      listenable: widget.store,
                      builder: (context, _) => switch (_page) {
                        0 => HomeScreen(
                          requests: widget.store.requests,
                          onRequest: _request,
                          onViewAll: () => setState(() => _page = 1),
                          onDetail: _detail,
                        ),
                        1 => PickupsScreen(
                          requests: widget.store.requests,
                          onRequest: () => _request(),
                          onDetail: _detail,
                        ),
                        _ => const _HowItWorks(),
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
                selectedIndex: _page,
                onDestinationSelected: (value) => setState(() => _page = value),
                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.grid_view_outlined),
                    selectedIcon: Icon(Icons.grid_view_rounded),
                    label: 'Overview',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.local_shipping_outlined),
                    selectedIcon: Icon(Icons.local_shipping_rounded),
                    label: 'My pickups',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.help_outline_rounded),
                    selectedIcon: Icon(Icons.help_rounded),
                    label: 'How it works',
                  ),
                ],
              ),
      );
    },
  );
}

class _HowItWorks extends StatelessWidget {
  const _HowItWorks();
  @override
  Widget build(BuildContext context) => const PageBody(
    maxWidth: 800,
    children: [
      SectionTitle(
        'A little sorting. Three simple steps.',
        subtitle: 'The collection journey planned for WasteWise.',
      ),
      Surface(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _GuideStep(
              '01',
              'Send a request',
              'Choose your materials, add the pickup address and tell us your preferred date.',
            ),
            Divider(height: 40),
            _GuideStep(
              '02',
              'Get a confirmed date',
              'A coordinator reviews the request, confirms a date and assigns a collector.',
            ),
            Divider(height: 40),
            _GuideStep(
              '03',
              'Hand over your recyclables',
              'The collector records the pickup. Centre staff then confirm receipt and the measured weight.',
            ),
          ],
        ),
      ),
      SizedBox(height: 24),
      Surface(
        color: Palette.mint,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'About this first version',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            SizedBox(height: 8),
            Text(
              'You can create requests and review their details. Scheduling, collector updates and centre receipts will be added in the next milestones.',
              style: TextStyle(height: 1.6),
            ),
          ],
        ),
      ),
    ],
  );
}

class _GuideStep extends StatelessWidget {
  const _GuideStep(this.number, this.title, this.text);
  final String number, title, text;
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      CircleAvatar(
        backgroundColor: Palette.mint,
        child: Text(
          number,
          style: TextStyle(
            color: Theme.of(context).colorScheme.primary,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      const SizedBox(width: 18),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              text,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                height: 1.6,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}
