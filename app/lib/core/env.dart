import 'package:flutter/foundation.dart';

/// Build-time configuration. Pass with:
///   flutter run --dart-define-from-file=env.json
///
/// Local (Firebase emulators, `firebase emulators:start` in ../firebase):
///   {"FIREBASE_EMULATOR_HOST": "127.0.0.1"}          (Android emulator: "10.0.2.2")
///
/// Hosted Firebase project: the public web/app config from the Firebase console
/// (Project settings > Your apps). These values are not secrets; all protection
/// is enforced by firestore.rules, storage.rules and the server functions.
/// The real project's values are in env.prod.json.
class Env {
  static const emulatorHost = String.fromEnvironment('FIREBASE_EMULATOR_HOST');
  static const apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
  static const messagingSenderId = String.fromEnvironment(
    'FIREBASE_MESSAGING_SENDER_ID',
  );
  static const authDomain = String.fromEnvironment('FIREBASE_AUTH_DOMAIN');
  static const _storageBucket = String.fromEnvironment(
    'FIREBASE_STORAGE_BUCKET',
  );
  static const _appIdWeb = String.fromEnvironment('FIREBASE_APP_ID_WEB');
  static const _appIdAndroid = String.fromEnvironment(
    'FIREBASE_APP_ID_ANDROID',
  );
  static const _appIdIos = String.fromEnvironment('FIREBASE_APP_ID_IOS');

  /// Where the Cloud Functions run on the emulators (functions/src/common.ts REGION).
  static const functionsRegion = 'europe-west1';

  /// Production runs the same functions on Vercel (free plan; see
  /// firebase/functions/src/http.ts), e.g. "https://lokma-api.vercel.app".
  /// Empty: the app calls Firebase Cloud Functions directly (emulators).
  static const apiBaseUrl = String.fromEnvironment('API_BASE_URL');

  /// Production photos live on Cloudinary (free plan). Public cloud name only.
  static const cloudinaryCloudName = String.fromEnvironment(
    'CLOUDINARY_CLOUD_NAME',
  );

  /// The emulators' project: "demo-" projects never touch real Google services.
  static const demoProjectId = 'demo-lokma';

  /// True when the app talks to the Firebase emulators on this machine.
  /// Never true for a hosted project.
  static bool get isLocal => emulatorHost.isNotEmpty;

  static String get appId {
    if (kIsWeb) return _appIdWeb;
    return switch (defaultTargetPlatform) {
      TargetPlatform.iOS || TargetPlatform.macOS => _appIdIos,
      _ => _appIdAndroid,
    };
  }

  static String get storageBucket => isLocal
      ? '$demoProjectId.appspot.com'
      : (_storageBucket.isNotEmpty
            ? _storageBucket
            : '$projectId.firebasestorage.app');

  static bool get isConfigured =>
      isLocal ||
      (apiKey.isNotEmpty &&
          projectId.isNotEmpty &&
          appId.isNotEmpty &&
          apiBaseUrl.isNotEmpty);

  /// Shows "Continue with Google" only once the Google provider is enabled in
  /// Firebase Authentication (pass GOOGLE_SIGN_IN=true in env.json), so the
  /// button never leads to an error.
  static const googleSignIn = bool.fromEnvironment('GOOGLE_SIGN_IN');
}

/// One-tap test accounts for the login screen, shown only when [Env.isLocal].
/// The emulator's sign-in function gives these addresses a fixed code
/// (TEST_CODES in firebase/functions/src/login.ts): no email is sent. Real
/// users sign in with a code sent to their email, or with Google.
class DevAccount {
  final String email;
  final String code;
  const DevAccount(this.email, this.code);
}

/// Um Jiris, the demo cook from scripts/seed-demo.mjs (has an approved kitchen).
const devSeller = DevAccount('cook@lokma.test', '101101');

/// The customer used by the integration tests.
const devShopper = DevAccount('shopper@lokma.test', '222222');
