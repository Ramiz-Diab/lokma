import 'package:flutter/material.dart';

import 'package:lokma/core/widgets.dart';
import 'package:lokma/data/labels.dart';
import 'package:lokma/data/models.dart';
import 'package:lokma/l10n/app_localizations.dart';

/// The kind-of-dish chips in the editor (light, hearty, vegan ...).
class TagPicker extends StatelessWidget {
  final Set<DishTag> selected;
  final void Function(DishTag tag, bool on) onChanged;
  const TagPicker({super.key, required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final t in DishTag.values)
          FilterChip(
            label: ChipText(t.label(l)),
            selected: selected.contains(t),
            onSelected: (v) => onChanged(t, v),
          ),
      ],
    );
  }
}
