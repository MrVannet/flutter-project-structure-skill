import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import 'config_reader.dart';

/// Starts Firebase once for every service that needs it, and checks that the
/// native registration belongs to the active flavor.
abstract class FirebaseSetup {
  static Future<void> ensureInitialized() async {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      throw StateError(
        'Firebase native configuration required for this platform',
      );
    }
    final expectedAppId = defaultTargetPlatform == TargetPlatform.android
        ? ConfigReader.firebaseAndroidAppId
        : ConfigReader.firebaseIosAppId;
    final expectedProject = ConfigReader.firebaseProjectId;
    if (expectedAppId.isEmpty || expectedProject.isEmpty) {
      throw StateError('Firebase registration missing');
    }
    final app = Firebase.apps.isEmpty
        ? await Firebase.initializeApp()
        : Firebase.app();
    if (app.options.projectId != expectedProject ||
        app.options.appId != expectedAppId) {
      throw StateError('Firebase registration does not match active flavor');
    }
  }
}
