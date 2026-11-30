/// Build-time configuration. Pass with:
///   flutter run --dart-define-from-file=env.json
/// where env.json holds SUPABASE_URL and SUPABASE_ANON_KEY (public, safe for the client;
/// all protection is enforced by Row Level Security on the server).
class Env {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
  static bool get isConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}
