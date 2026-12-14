/// Build-time configuration. Pass with:
///   flutter run --dart-define-from-file=env.json
/// where env.json holds SUPABASE_URL and SUPABASE_ANON_KEY (public, safe for the client;
/// all protection is enforced by Row Level Security on the server).
class Env {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
  static bool get isConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

  /// Shows "Continue with Google" only once the Google provider is set up in
  /// Supabase (pass GOOGLE_SIGN_IN=true in env.json), so the button never
  /// leads to an error page.
  static const googleSignIn = bool.fromEnvironment('GOOGLE_SIGN_IN');

  /// Where Google sends the user back to on Android and iOS (see
  /// AndroidManifest.xml and Info.plist). Must be in Supabase's redirect URLs.
  static const authRedirectMobile = 'com.lokma.lokma://login-callback';

  /// True when the app talks to a Supabase stack on this machine
  /// (`npx supabase start`). Never true for a hosted project.
  static bool get isLocal {
    final host = Uri.tryParse(supabaseUrl)?.host ?? '';
    return host == '127.0.0.1' || host == 'localhost' || host == '10.0.2.2';
  }
}

/// One-tap test accounts for the login screen, shown only when [Env.isLocal].
/// They use the local stack's fixed phone codes (`test_otp` in
/// supabase/config.jsonc): no SMS is sent and nothing is paid. Real users sign
/// in by email code or Google.
class DevAccount {
  final String phone;
  final String code;
  const DevAccount(this.phone, this.code);
}

/// Um Jiris, the demo cook from scripts/seed-demo.mjs (has an approved kitchen).
const devSeller = DevAccount('+972500000101', '101101');

/// The customer used by the integration tests.
const devShopper = DevAccount('+972500000002', '222222');
