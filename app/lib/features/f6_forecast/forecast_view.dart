import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:lokma/core/errors.dart';
import 'package:lokma/core/providers.dart';
import 'package:lokma/core/theme.dart';
import 'package:lokma/core/widgets.dart';
import 'package:lokma/data/ai.dart';
import 'package:lokma/l10n/app_localizations.dart';
import 'package:lokma/features/kitchen/kitchen_providers.dart';
import 'package:lokma/features/f1_ai_search/widgets/ai_panel.dart';

final _forecastProvider = FutureProvider.autoDispose<AiForecast>((ref) {
  final locale = ref.watch(localeProvider).languageCode;
  return ref.watch(aiRepositoryProvider).forecast(locale);
});

/// Cook's demand forecast for tomorrow: how many portions to make, to sell out without waste.
class ForecastView extends ConsumerWidget {
  const ForecastView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(_forecastProvider);
    return RefreshIndicator(
      onRefresh: () => ref.refresh(_forecastProvider.future),
      child: async.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: LokmaColors.aiPurple),
        ),
        error: (e, _) => ListView(
          children: [
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(friendlyError(e, l)),
            ),
          ],
        ),
        data: (f) {
          final dayName = DateFormat.EEEE(l.localeName).format(f.day);
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              AiPanel(
                title: l.forecastTitle(dayName),
                child: f.rows.isEmpty
                    ? Text(l.forecastEmpty)
                    : Column(
                        children: f.rows
                            .map((r) => _Row(row: r, day: f.day))
                            .toList(),
                      ),
              ),
              if (f.tip != null)
                AiPanel(
                  title: '💡',
                  child: Text(f.tip!, style: const TextStyle(height: 1.5)),
                ),
              const SizedBox(height: 8),
              Text(
                l.forecastHonest,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, color: LokmaColors.muted),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Row extends ConsumerStatefulWidget {
  final ForecastRow row;
  final DateTime day;
  const _Row({required this.row, required this.day});

  @override
  ConsumerState<_Row> createState() => _RowState();
}

class _RowState extends ConsumerState<_Row> {
  bool _busy = false;
  bool _done = false;

  Future<void> _apply() async {
    final l = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      await ref
          .read(kitchenRepositoryProvider)
          .setPortions(widget.row.dishId, widget.day, widget.row.suggested);
      ref.invalidate(myDishesProvider);
      setState(() => _done = true);
    } catch (e) {
      if (mounted) showSnack(context, friendlyError(e, l));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final r = widget.row;
    String n(double v) =>
        v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${r.dishName}: ${l.cookN(r.suggested)}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  [
                    r.byWeekday
                        ? l.forecastBasisWeekday(n(r.avgSold))
                        : l.forecastBasisOverall(n(r.avgSold)),
                    if (r.avgLeftover >= 1) l.leftoverAvg(n(r.avgLeftover)),
                    if (r.confidence == 'low') l.confidenceLow,
                  ].join(' · '),
                  style: const TextStyle(
                    fontSize: 12,
                    color: LokmaColors.muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _done
              ? Text(
                  l.applied,
                  style: const TextStyle(
                    color: LokmaColors.olive,
                    fontWeight: FontWeight.w700,
                  ),
                )
              : OutlinedButton(
                  onPressed: _busy ? null : _apply,
                  child: Text(l.applySuggestion),
                ),
        ],
      ),
    );
  }
}
