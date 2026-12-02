import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/env.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Western digits everywhere (prices and portions already use them): no "الجمعة ٤".
  for (final locale in const ['ar', 'he', 'en']) {
    DateFormat.useNativeDigitsByDefaultFor(locale, false);
  }
  if (!Env.isConfigured) {
    runApp(const ConfigErrorApp());
    return;
  }
  await Supabase.initialize(
    url: Env.supabaseUrl,
    publishableKey: Env.supabaseAnonKey,
  );
  runApp(const ProviderScope(child: LokmaApp()));
}
