import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'screens/welcome_screen.dart';
import 'theme.dart';

void main() => runApp(const LokmaApp());

class LokmaApp extends StatelessWidget {
  const LokmaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'لُقمة',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      // النموذج بالعربي بس. العبري والإنجليزي بيجوا بالتطبيق الحقيقي.
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('he'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const WelcomeScreen(),
    );
  }
}
