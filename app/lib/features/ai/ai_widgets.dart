import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/providers.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/ai.dart';
import '../../data/labels.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';

final aiRepositoryProvider = Provider<AiRepository>(
  (ref) => AiRepository(ref.watch(supabaseProvider)),
);

/// Translates a server reason code into a short line for the user.
String reasonText(AiReason r, AppLocalizations l) {
  String tag(Object? v) => v is String && DishTag.values.any((t) => t.name == v)
      ? DishTag.fromDb(v).label(l)
      : '$v';
  String allergen(Object? v) =>
      v is String && Allergen.values.any((a) => a.db == v)
      ? Allergen.fromDb(v).label(l)
      : '$v';
  return switch (r.code) {
    'price' => l.rPrice(formatShekels((r.value as num).toInt())),
    'tag' => '✓ ${tag(r.value)}',
    'without' => l.rWithout(allergen(r.value)),
    'keyword' => '✓ ${r.value}',
    'taste' => l.rTaste(tag(r.value)),
    'kitchen_again' => l.rKitchenAgain,
    'top_rated' => l.rTopRated,
    _ => '',
  };
}

/// Purple panel that frames anything produced by AI.
class AiPanel extends StatelessWidget {
  final String title;
  final Widget child;
  final bool usedModel;
  const AiPanel({
    super.key,
    required this.title,
    required this.child,
    this.usedModel = true,
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: LokmaColors.aiTint,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: LokmaColors.aiPurple.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              usedModel ? const AiBadge() : _BasicBadge(label: l.basicSearch),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: LokmaColors.aiPurple,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

class _BasicBadge extends StatelessWidget {
  final String label;
  const _BasicBadge({required this.label});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: LokmaColors.aiPurple.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      label,
      style: const TextStyle(
        color: LokmaColors.aiPurple,
        fontSize: 11,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}
