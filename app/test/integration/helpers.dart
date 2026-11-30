import 'package:lokma/core/env.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Signs in with a local test number. Waits and retries when the
/// local SMS rate limit (one code per number every few seconds) kicks in.
Future<SupabaseClient> loginTestUser(String phone, String code) async {
  final c = SupabaseClient(Env.supabaseUrl, Env.supabaseAnonKey);
  for (var attempt = 0; ; attempt++) {
    try {
      await c.auth.signInWithOtp(phone: phone);
      break;
    } on AuthException catch (e) {
      if (e.statusCode != '429' || attempt >= 10) rethrow;
      await Future<void>.delayed(const Duration(seconds: 2));
    }
  }
  await c.auth.verifyOTP(type: OtpType.sms, phone: phone, token: code);
  return c;
}
