import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lokma/l10n/app_localizations.dart';

class NoKitchen extends StatelessWidget {
  const NoKitchen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('👩‍🍳', style: TextStyle(fontSize: 64)),
            const SizedBox(height: 12),
            Text(
              l.startKitchenTitle,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(l.startKitchenBody, textAlign: TextAlign.center),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () => context.push('/kitchen/setup'),
              child: Text(l.startKitchenCta),
            ),
          ],
        ),
      ),
    );
  }
}
