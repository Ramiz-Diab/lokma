import 'package:flutter/material.dart';

import 'package:lokma/core/format.dart';
import 'package:lokma/core/theme.dart';
import 'package:lokma/data/ai.dart';
import 'package:lokma/l10n/app_localizations.dart';

/// Under "AI, write it for me": the suggested price range, the market price,
/// and a reminder to check the allergens the AI guessed.
class AiDraftNote extends StatelessWidget {
  final AiDraft draft;
  const AiDraftNote({super.key, required this.draft});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(
        [
          l.suggestedPrice(
            formatShekels(draft.priceLowAgorot),
            formatShekels(draft.priceHighAgorot),
          ),
          if (draft.marketMedianAgorot != null)
            l.marketPrice(formatShekels(draft.marketMedianAgorot!)),
          if (draft.allergens.isNotEmpty) l.aiAllergenNote,
        ].join('\n'),
        style: const TextStyle(
          fontSize: 12,
          color: LokmaColors.aiPurple,
          height: 1.5,
        ),
      ),
    );
  }
}
