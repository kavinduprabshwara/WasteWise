import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'app.dart';
import 'firebase_options.dart';
import 'firebase_startup.dart';
import 'resident_access.dart';
import 'connected_app.dart';
import 'services/resident_auth.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // Web is the first Firebase target. Other platforms keep the resident demo.
  if (!kIsWeb) {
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
          options: DefaultFirebaseOptions.currentPlatform,
        );
      },
    ),
  );
}
