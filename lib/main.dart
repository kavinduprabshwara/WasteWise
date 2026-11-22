import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'app.dart';
import 'firebase_options.dart';
import 'firebase_options_android.dart' as android_config;
import 'firebase_startup.dart';
import 'resident_access.dart';
import 'connected_app.dart';
import 'services/resident_auth.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // Android and web use Firebase; other targets retain the local practice app.
  if (!kIsWeb && defaultTargetPlatform != TargetPlatform.android) {
    runApp(const WasteWiseApp());
    return;
  }

  runApp(
    FirebaseStartup(
      connectedBuilder: (_) => ResidentAccess(
        auth: FirebaseResidentAuth(),
        signedInBuilder: (user, exit) =>
            ConnectedApp(account: user, onExit: exit),
      ),
      initialize: () async {
        await Firebase.initializeApp(
          options: kIsWeb
              ? DefaultFirebaseOptions.currentPlatform
              : android_config.DefaultFirebaseOptions.currentPlatform,
        );
      },
    ),
  );
}
