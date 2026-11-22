import 'package:flutter/material.dart';

import 'app.dart';
import 'theme.dart';
import 'preferences.dart';
import 'widgets/common.dart';

/// Keeps connection errors separate from the independently usable practice app.
class FirebaseStartup extends StatefulWidget {
  const FirebaseStartup({
    super.key,
    required this.initialize,
    this.connectedBuilder,
  });

  final Future<void> Function() initialize;
  final WidgetBuilder? connectedBuilder;

  @override
  State<FirebaseStartup> createState() => _FirebaseStartupState();
}

class _FirebaseStartupState extends State<FirebaseStartup> {
  late Future<void> _initialization;
  bool _practiceOnly = false;

  @override
  void initState() {
    super.initState();
    _initialization = Future<void>.sync(widget.initialize);
  }

  void _retry() {
    setState(() {
      _initialization = Future<void>.sync(widget.initialize);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_practiceOnly) return const WasteWiseApp();

    return FutureBuilder<void>(
      future: _initialization,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.done &&
            !snapshot.hasError) {
          return widget.connectedBuilder?.call(context) ?? const WasteWiseApp();
        }

        final failed =
            snapshot.connectionState == ConnectionState.done &&
            snapshot.hasError;
        return MaterialApp(
          title: 'WasteWise',
          theme: buildTheme(),
          darkTheme: buildTheme(dark: true),
          themeMode: PreferencesScope.modeOf(context),
          debugShowCheckedModeBanner: false,
          home: Scaffold(
            body: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(28),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 400),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Brand(),
                        const SizedBox(height: 36),
                        if (failed)
                          Icon(
                            Icons.wifi_off_rounded,
                            color: Theme.of(context).colorScheme.primary,
                            size: 44,
                          )
                        else
                          const CircularProgressIndicator(),
                        const SizedBox(height: 24),
                        Text(
                          failed ? 'Unable to connect' : 'Opening WasteWise',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 23,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          failed
                              ? 'Check your internet connection and try again. You can also explore the resident demo in practice mode.'
                              : 'Getting the app ready for you.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                            height: 1.6,
                          ),
                        ),
                        if (failed) ...[
                          const SizedBox(height: 24),
                          FilledButton.icon(
                            onPressed: _retry,
                            icon: const Icon(Icons.refresh_rounded),
                            label: const Text('Try again'),
                          ),
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: () {
                              setState(() => _practiceOnly = true);
                            },
                            child: const Text('Continue in practice mode'),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
