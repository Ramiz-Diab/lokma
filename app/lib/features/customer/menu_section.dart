import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/errors.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import 'cart_screen.dart';
import 'customer_providers.dart';
import 'menu_widgets.dart';

/// Day picker + the list of dishes published for that day.
class MenuSection extends ConsumerWidget {
  const MenuSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final offset = ref.watch(menuDayProvider);
    final day = todayLocal().add(Duration(days: offset));
    final menu = ref.watch(menuProvider);
    final tag = ref.watch(homeTagProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: 7,
            separatorBuilder: (_, _) => const SizedBox(width: 6),
            itemBuilder: (context, i) => ChoiceChip(
              label: ChipText(
                i == 0
                    ? l.today
                    : i == 1
                    ? l.tomorrow
                    : DateFormat.E(l.localeName)
                          .add_d()
                          .format(todayLocal().add(Duration(days: i))),
              ),
              selected: offset == i,
              onSelected: (_) => ref.read(menuDayProvider.notifier).set(i),
            ),
          ),
        ),
        const SizedBox(height: 8),
        ...menu.when(
          loading: () => [
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            ),
          ],
          error: (e, _) => [
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Text(friendlyError(e, l), textAlign: TextAlign.center),
                  TextButton(
                    onPressed: () => ref.invalidate(menuProvider),
                    child: Text(l.retry),
                  ),
                ],
              ),
            ),
          ],
          data: (all) {
            final items = tag == null
                ? all
                : all.where((m) => m.dish.tags.contains(tag)).toList();
            return items.isEmpty
                ? [
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 32),
                      child: Text(
                        l.noDishesYet,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: LokmaColors.muted),
                      ),
                    ),
                  ]
                : items
                      .map(
                        (m) => MenuDishCard(
                          item: m,
                          day: day,
                          onTap: () =>
                              context.push('/dish/${m.dish.id}?day=$offset'),
                          onAdd: () => quickAdd(context, ref, m, day),
                        ),
                      )
                      .toList();
          },
        ),
      ],
    );
  }
}
