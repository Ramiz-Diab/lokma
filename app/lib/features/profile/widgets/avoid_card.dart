import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lokma/core/avoid.dart';
import 'package:lokma/core/errors.dart';
import 'package:lokma/core/providers.dart';
import 'package:lokma/core/theme.dart';
import 'package:lokma/core/widgets.dart';
import 'package:lokma/data/models.dart';
import 'package:lokma/l10n/app_localizations.dart';

/// "What AI avoids for you": chips the customer taps, saved to the profile.
/// The common allergens show first; the rare ones open with "more".
/// Nuts and peanuts are one chip: the app already treats them as one.
class AvoidCard extends ConsumerStatefulWidget {
  const AvoidCard({super.key});

  @override
  ConsumerState<AvoidCard> createState() => _AvoidCardState();
}

/// One chip: a label and the allergens it stands for.
typedef _AvoidChoice = ({
  String Function(AppLocalizations) label,
  Set<Allergen> allergens,
});

final List<_AvoidChoice> _commonChoices = [
  (label: (l) => l.allergen_gluten, allergens: {Allergen.gluten}),
  (label: (l) => l.allergen_dairy, allergens: {Allergen.dairy}),
  (label: (l) => l.allergen_eggs, allergens: {Allergen.eggs}),
  (label: (l) => l.avoidNuts, allergens: {Allergen.treeNuts, Allergen.peanuts}),
  (label: (l) => l.allergen_sesame, allergens: {Allergen.sesame}),
  (label: (l) => l.allergen_fish, allergens: {Allergen.fish}),
];

final List<_AvoidChoice> _rareChoices = [
  (label: (l) => l.allergen_shellfish, allergens: {Allergen.shellfish}),
  (label: (l) => l.allergen_soy, allergens: {Allergen.soy}),
  (label: (l) => l.allergen_celery, allergens: {Allergen.celery}),
  (label: (l) => l.allergen_mustard, allergens: {Allergen.mustard}),
  (label: (l) => l.allergen_sulphites, allergens: {Allergen.sulphites}),
];

class _AvoidCardState extends ConsumerState<AvoidCard> {
  Set<Allergen>? _pending;
  bool _showRare = false;

  Future<void> _toggle(Set<Allergen> group, bool on) async {
    final l = AppLocalizations.of(context);
    final next = Set<Allergen>.of(_pending ?? ref.read(avoidProvider));
    on ? next.addAll(group) : next.removeAll(group);
    setState(() => _pending = next);
    try {
      await saveAvoid(ref, next);
    } catch (e) {
      if (mounted) {
        setState(() => _pending = null);
        showSnack(context, friendlyError(e, l));
      }
    }
  }

  Widget _chip(AppLocalizations l, _AvoidChoice c, Set<Allergen> avoid) {
    final on = c.allergens.any(avoid.contains);
    return FilterChip(
      key: Key('avoid_${c.allergens.first.db}'),
      label: Text(c.label(l)),
      selected: on,
      onSelected: (v) => _toggle(c.allergens, v),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final signedIn = ref.watch(sessionProvider) != null;
    final saved = ref.watch(avoidProvider);
    if (_pending != null &&
        _pending!.length == saved.length &&
        _pending!.containsAll(saved)) {
      _pending = null;
    }
    final avoid = _pending ?? saved;
    // A rare allergen already chosen keeps the rare chips open, so it is never hidden.
    final rareChosen = _rareChoices.any((c) => c.allergens.any(avoid.contains));
    final showRare = _showRare || rareChosen;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      decoration: BoxDecoration(
        color: LokmaColors.panel,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionTitle(l.avoidTitle, ai: true),
          const SizedBox(height: 4),
          Text(
            signedIn ? l.avoidBody : l.avoidGuest,
            style: const TextStyle(
              fontSize: 13,
              color: LokmaColors.muted,
              height: 1.4,
            ),
          ),
          if (signedIn) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in _commonChoices) _chip(l, c, avoid),
                if (showRare)
                  for (final c in _rareChoices) _chip(l, c, avoid),
              ],
            ),
            if (!rareChosen)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  key: const Key('avoid_more'),
                  onPressed: () => setState(() => _showRare = !_showRare),
                  icon: Icon(showRare ? Icons.expand_less : Icons.expand_more),
                  label: Text(showRare ? l.avoidLess : l.avoidMore),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
