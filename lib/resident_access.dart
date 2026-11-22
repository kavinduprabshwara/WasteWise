import 'package:flutter/material.dart';
import 'app.dart';
import 'screens/auth_screen.dart';
import 'screens/welcome_screen.dart';
import 'services/resident_auth.dart';
import 'theme.dart';
import 'preferences.dart';

class ResidentAccess extends StatefulWidget {
  const ResidentAccess({
    super.key,
    required this.auth,
    this.signedInBuilder,
    this.showWelcome = true,
  });
  final ResidentAuth auth;
  final bool showWelcome;
  final Widget Function(ResidentAccount, Future<void> Function())?
  signedInBuilder;
  @override
  State<ResidentAccess> createState() => _ResidentAccessState();
}

class _ResidentAccessState extends State<ResidentAccess> {
  late Stream<ResidentAccount?> _session;
  bool _practice = false;
  bool _started = false;
  @override
  void initState() {
    super.initState();
    _session = widget.auth.authStateChanges();
  }

  Widget _navigator(String id, Widget child) => Navigator(
    key: ValueKey(id),
    onGenerateRoute: (_) => MaterialPageRoute<void>(builder: (_) => child),
  );

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'WasteWise',
    debugShowCheckedModeBanner: false,
    theme: buildTheme(),
    darkTheme: buildTheme(dark: true),
    themeMode: PreferencesScope.modeOf(context),
    home: _practice
        ? _navigator(
            'guest',
            ResidentExperience(
              onExit: () async {
                setState(() {
                  _session = widget.auth.authStateChanges();
                  _practice = false;
                });
              },
            ),
          )
        : StreamBuilder<ResidentAccount?>(
            stream: _session,
            builder: (context, snapshot) {
              if (widget.showWelcome && !_started) {
                return _navigator(
                  'welcome',
                  WelcomeScreen(
                    onGetStarted: () => setState(() => _started = true),
                  ),
                );
              }
              if (snapshot.hasError) {
                return Scaffold(
                  body: SafeArea(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'Unable to restore your session. Please try again.',
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 16),
                            FilledButton(
                              onPressed: () => setState(
                                () => _session = widget.auth.authStateChanges(),
                              ),
                              child: const Text('Try again'),
                            ),
                            TextButton(
                              onPressed: () => setState(() => _practice = true),
                              child: const Text('Explore in practice mode'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                );
              }
              final user = snapshot.data;
              if (user != null) {
                return _navigator(
                  'resident-${user.id}',
                  widget.signedInBuilder?.call(user, widget.auth.signOut) ??
                      ResidentExperience(
                        accountEmail: user.email,
                        onExit: widget.auth.signOut,
                      ),
                );
              }
              return _navigator(
                'sign-in',
                AuthScreen(
                  auth: widget.auth,
                  onPractice: () => setState(() => _practice = true),
                ),
              );
            },
          ),
  );
}
