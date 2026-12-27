import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lokma/core/errors.dart';
import 'package:lokma/core/theme.dart';
import 'package:lokma/core/widgets.dart';
import 'package:lokma/data/models.dart';
import 'package:lokma/l10n/app_localizations.dart';
import 'package:lokma/features/f6_forecast/forecast_view.dart';
import 'package:lokma/features/f5_kitchen_orders/kitchen_orders_view.dart';
import 'package:lokma/features/kitchen/kitchen_providers.dart';
import 'package:lokma/features/kitchen/widgets/no_kitchen.dart';
import 'package:lokma/features/kitchen/widgets/status_banner.dart';
import 'package:lokma/features/kitchen/widgets/dish_row.dart';
import 'package:lokma/features/kitchen/widgets/error_retry.dart';

/// The cook's home: kitchen status, dishes, and portions per day.
class KitchenTab extends ConsumerStatefulWidget {
  const KitchenTab({super.key});

  @override
  ConsumerState<KitchenTab> createState() => _KitchenTabState();
}

class _KitchenTabState extends ConsumerState<KitchenTab> {
  int _dayOffset = 0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final kitchenAsync = ref.watch(myKitchenProvider);
    return kitchenAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => ErrorRetry(
        message: friendlyError(e, l),
        onRetry: () => ref.invalidate(myKitchenProvider),
      ),
      data: (kitchen) => kitchen == null
          ? const NoKitchen()
          : DefaultTabController(
              length: 3,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
                    child: Row(
                      children: [
                        LokmaLogo(name: l.appName, size: 22),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: LokmaColors.ink,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            l.kitchenBadge,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  TabBar(
                    tabs: [
                      Tab(text: l.kitchenOrdersTab),
                      Tab(text: l.kitchenMenuTab),
                      Tab(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(aiIcon, size: 16),
                            const SizedBox(width: 4),
                            Text(l.forecastTab),
                          ],
                        ),
                      ),
                    ],
                  ),
                  Expanded(
                    child: TabBarView(
                      children: [
                        const KitchenOrdersView(),
                        _buildKitchen(context, l, kitchen),
                        const ForecastView(),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildKitchen(BuildContext context, AppLocalizations l, Kitchen k) {
    final dishes = ref.watch(myDishesProvider);
    final day = todayLocal().add(Duration(days: _dayOffset));
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: LokmaColors.ink,
        foregroundColor: Colors.white,
        shape: const StadiumBorder(),
        icon: const Icon(Icons.add),
        label: Text(l.addDish),
        onPressed: () => context.push('/kitchen/dish'),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(myKitchenProvider);
          await ref.read(myDishesProvider.future);
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 96),
          children: [
            Row(
              children: [
                Expanded(child: ScreenTitle(k.name)),
                IconButton(
                  tooltip: l.kitchenEditTitle,
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => context.push('/kitchen/setup'),
                ),
              ],
            ),
            StatusBanner(status: k.status),
            const SizedBox(height: 16),
            Text(
              l.portionsFor,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: 7,
                separatorBuilder: (_, _) => const SizedBox(width: 6),
                itemBuilder: (context, i) {
                  final d = todayLocal().add(Duration(days: i));
                  final label = i == 0
                      ? l.today
                      : i == 1
                      ? l.tomorrow
                      : DateFormat.E(l.localeName).add_d().format(d);
                  return ChoiceChip(
                    label: ChipText(label),
                    selected: _dayOffset == i,
                    onSelected: (_) => setState(() => _dayOffset = i),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            Text(
              l.myDishes,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            ...dishes.when(
              loading: () => [
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                ),
              ],
              error: (e, _) => [
                ErrorRetry(
                  message: friendlyError(e, l),
                  onRetry: () => ref.invalidate(myDishesProvider),
                ),
              ],
              data: (list) => list.isEmpty
                  ? [
                      Padding(
                        padding: const EdgeInsets.all(32),
                        child: Text(
                          l.noDishes,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: LokmaColors.muted),
                        ),
                      ),
                    ]
                  : list.map((d) => DishRow(dish: d, day: day)).toList(),
            ),
          ],
        ),
      ),
    );
  }
}
