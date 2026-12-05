import 'package:flutter/material.dart';

class BackNavigator extends StatefulWidget {
  const BackNavigator({super.key, required this.child});

  final Widget child;

  @override
  State<BackNavigator> createState() => _BackNavigatorState();
}

class _BackNavigatorState extends State<BackNavigator> {
  final navigator = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) => NavigatorPopHandler<Object?>(
    onPopWithResult: (result) => navigator.currentState?.maybePop(result),
    child: Navigator(
      key: navigator,
      onGenerateRoute: (_) =>
          MaterialPageRoute<void>(builder: (_) => widget.child),
    ),
  );
}
