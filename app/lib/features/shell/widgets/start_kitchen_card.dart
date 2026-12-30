import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lokma/core/theme.dart';
import 'package:lokma/l10n/app_localizations.dart';

class StartKitchenCard extends StatelessWidget {
  final bool signedIn;
  const StartKitchenCard({super.key, required this.signedIn});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: LokmaColors.aiTint,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l.startKitchenTitle,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            l.startKitchenBody,
            style: const TextStyle(color: Color(0xFF431407), height: 1.45),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () =>
                context.push(signedIn ? '/kitchen/setup' : '/login'),
            child: Text(l.startKitchenCta),
          ),
        ],
      ),
    );
  }
}
