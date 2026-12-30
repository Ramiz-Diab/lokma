import 'package:flutter/material.dart';
import 'package:lokma/core/theme.dart';
import 'package:lokma/core/widgets.dart';
import 'package:lokma/data/labels.dart';
import 'package:lokma/data/models.dart';
import 'package:lokma/l10n/app_localizations.dart';

class AllergenBox extends StatelessWidget {
  final Dish dish;
  const AllergenBox({super.key, required this.dish});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF1E6),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.warning_amber_rounded, color: Color(0xFFC2410C)),
              const SizedBox(width: 6),
              Text(
                l.allergensTitle,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // Never claim "allergen-free": only what the cook declared.
          if (dish.allergens.isEmpty)
            Text(l.noKnownAllergens)
          else
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: dish.allergens
                  .map(
                    (a) => Chip(
                      label: ChipText(a.label(l)),
                      backgroundColor: Colors.white,
                      visualDensity: VisualDensity.compact,
                    ),
                  )
                  .toList(),
            ),
          const SizedBox(height: 6),
          Text(
            l.allergyAdvice,
            style: const TextStyle(fontSize: 12, color: LokmaColors.muted),
          ),
        ],
      ),
    );
  }
}
