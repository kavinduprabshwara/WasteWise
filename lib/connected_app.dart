import 'package:flutter/material.dart';
import 'data/collection_repository.dart';
import 'models/collection.dart';
import 'screens/connected_home.dart';
import 'screens/profile_editor.dart';
import 'services/resident_auth.dart';
import 'widgets/cloud_widgets.dart';

class ConnectedApp extends StatefulWidget {
  const ConnectedApp({
    super.key,
    required this.account,
    required this.onExit,
    this.repository,
  });
  final ResidentAccount account;
  final Future<void> Function() onExit;
  final CollectionRepository? repository;
  @override
  State<ConnectedApp> createState() => _ConnectedAppState();
}

class _ConnectedAppState extends State<ConnectedApp> {
  late final repository =
      widget.repository ?? CollectionRepository(account: widget.account);
  late var profile = repository.watchProfile();
  @override
  Widget build(BuildContext context) => StreamBuilder<UserProfile?>(
    stream: profile,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('WasteWise'),
            actions: [
              IconButton(
                tooltip: 'Sign out',
                onPressed: () async {
                  try {
                    await widget.onExit();
                  } catch (e) {
                    if (context.mounted) showFailure(context, e);
                  }
                },
                icon: const Icon(Icons.logout_rounded),
              ),
            ],
          ),
          body: RetryView(
            error: snapshot.error!,
            onRetry: () => setState(() => profile = repository.watchProfile()),
          ),
        );
      }
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const Scaffold(body: LoadingView());
      }
      final user = snapshot.data;
      final child = user == null
          ? ProfileEditor(
              repository: repository,
              onSaved: () {},
              onExit: widget.onExit,
            )
          : ConnectedHome(
              repository: repository,
              user: user,
              onExit: widget.onExit,
            );
      return Navigator(
        key: ValueKey(
          'workflow-${user?.role.name ?? 'onboarding'}-${readDate(user?.data['updatedAt'])?.microsecondsSinceEpoch}',
        ),
        onGenerateRoute: (_) => MaterialPageRoute<void>(builder: (_) => child),
      );
    },
  );
}
