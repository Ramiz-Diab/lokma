import 'package:flutter/material.dart';
import 'package:lokma/core/theme.dart';
import 'package:lokma/core/widgets.dart';
import 'package:lokma/data/labels.dart';
import 'package:lokma/data/models.dart';
import 'package:lokma/l10n/app_localizations.dart';

class AllergenSection extends StatelessWidget {
  final Set<Allergen> allergens;
  final bool confirmed;
  final void Function(Allergen, bool) onToggle;
  final ValueChanged<bool> onConfirm;

  const AllergenSection({
    super.key,
    required this.allergens,
    required this.confirmed,
    required this.onToggle,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF1E6),
        borderRadius: BorderRadius.circular(14),
        border: confirmed ? null : Border.all(color: const Color(0xFFF3C9A8)),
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
          const SizedBox(height: 4),
          Text(l.allergensHelp, style: const TextStyle(fontSize: 12)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: Allergen.values
                .map(
                  (a) => FilterChip(
                    label: ChipText(a.label(l)),
                    selected: allergens.contains(a),
                    onSelected: (v) => onToggle(a, v),
                  ),
                )
                .toList(),
          ),
          CheckboxListTile(
            key: const Key('allergenConfirm'),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: confirmed,
            onChanged: (v) => onConfirm(v ?? false),
            title: Text(
              l.allergensConfirm,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          if (!confirmed)
            Text(
              l.allergensMustConfirm,
              style: const TextStyle(
                color: LokmaColors.terracotta,
                fontSize: 12,
              ),
            ),
        ],
      ),
    );
  }
}
