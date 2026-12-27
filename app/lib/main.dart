import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:lokma/app.dart';
import 'package:lokma/core/backend.dart';
import 'package:lokma/core/env.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  for (final locale in const ['ar', 'he', 'en']) {
    DateFormat.useNativeDigitsByDefaultFor(locale, false);
  }
  if (!Env.isConfigured) {
    runApp(const ConfigErrorApp());
    return;
  }
  await initFirebase();
  runApp(const ProviderScope(child: LokmaApp()));
}
