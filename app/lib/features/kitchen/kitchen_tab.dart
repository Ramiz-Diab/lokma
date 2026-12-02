import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/errors.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../ai/forecast_view.dart';
import 'kitchen_orders_view.dart';
import 'kitchen_providers.dart';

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
      error: (e, _) => _ErrorRetry(
        message: friendlyError(e, l),
        onRetry: () => ref.invalidate(myKitchenProvider),
      ),
      data: (kitchen) => kitchen == null
          ? const _NoKitchen()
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
            _StatusBanner(status: k.status),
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
                _ErrorRetry(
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
                  : list.map((d) => _DishRow(dish: d, day: day)).toList(),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoKitchen extends StatelessWidget {
  const _NoKitchen();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('👩‍🍳', style: TextStyle(fontSize: 64)),
            const SizedBox(height: 12),
            Text(
              l.startKitchenTitle,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(l.startKitchenBody, textAlign: TextAlign.center),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () => context.push('/kitchen/setup'),
              child: Text(l.startKitchenCta),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  final KitchenStatus status;
  const _StatusBanner({required this.status});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final (text, color, icon) = switch (status) {
      KitchenStatus.pending => (
        l.kitchenPending,
        const Color(0xFFC2410C),
        Icons.hourglass_top,
      ),
      KitchenStatus.approved => (
        l.kitchenApproved,
        LokmaColors.olive,
        Icons.check_circle,
      ),
      KitchenStatus.suspended => (
        l.kitchenSuspended,
        LokmaColors.terracotta,
        Icons.block,
      ),
    };
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: TextStyle(color: color)),
          ),
        ],
      ),
    );
  }
}

class _DishRow extends ConsumerStatefulWidget {
  final Dish dish;
  final DateTime day;
  const _DishRow({required this.dish, required this.day});

  @override
  ConsumerState<_DishRow> createState() => _DishRowState();
}

class _DishRowState extends ConsumerState<_DishRow> {
  bool _busy = false;

  Future<void> _set(int total) async {
    final l = AppLocalizations.of(context);
    if (total < 0) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(kitchenRepositoryProvider)
          .setPortions(widget.dish.id, widget.day, total);
      ref.invalidate(myDishesProvider);
    } catch (e) {
      if (mounted) showSnack(context, friendlyError(e, l));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _askNumber(int current) async {
    final l = AppLocalizations.of(context);
    final c = TextEditingController(text: '$current');
    final v = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.setPortions),
        content: TextField(
          controller: c,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, int.tryParse(c.text)),
            child: Text(l.save),
          ),
        ],
      ),
    );
    c.dispose();
    if (v != null) await _set(v.clamp(0, 500));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final d = widget.dish;
    final dd = d.dayOf(widget.day);
    final total = dd?.portionsTotal ?? 0;
    final repo = ref.read(kitchenRepositoryProvider);
    return Card(
      color: LokmaColors.panel,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/kitchen/dish', extra: d),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 60,
                height: 60,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: LokmaColors.aiTint,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: d.photoPath == null
                    ? const Center(
                        child: Icon(
                          Icons.add_a_photo_outlined,
                          color: LokmaColors.accentDeep,
                        ),
                      )
                    : Image.network(
                        repo.publicPhotoUrl(d.photoPath!),
                        fit: BoxFit.cover,
                      ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      d.name,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      formatShekels(d.priceAgorot),
                      style: const TextStyle(color: LokmaColors.terracotta),
                    ),
                    if (d.photoPath == null)
                      Text(
                        l.noPhotoYet,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: LokmaColors.accentDeep,
                        ),
                      ),
                    if (!d.allergensConfirmed)
                      Text(
                        l.allergensNotConfirmed,
                        style: const TextStyle(
                          fontSize: 11,
                          color: LokmaColors.terracotta,
                        ),
                      )
                    else if (!d.isActive)
                      Text(
                        l.dishHidden,
                        style: const TextStyle(
                          fontSize: 11,
                          color: LokmaColors.muted,
                        ),
                      )
                    else
                      Text(
                        dd == null || total == 0
                            ? l.notCooking
                            : l.portionsLeft(dd.portionsLeft, dd.portionsTotal),
                        style: const TextStyle(
                          fontSize: 12,
                          color: LokmaColors.muted,
                        ),
                      ),
                  ],
                ),
              ),
              IconButton(
                onPressed: _busy || total == 0 ? null : () => _set(total - 1),
                icon: const Icon(Icons.remove_circle_outline),
              ),
              InkWell(
                onTap: _busy ? null : () => _askNumber(total),
                child: SizedBox(
                  width: 32,
                  child: Text(
                    '$total',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              IconButton(
                onPressed: _busy ? null : () => _set(total + 1),
                icon: const Icon(Icons.add_circle_outline),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ErrorRetry extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorRetry({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            OutlinedButton(onPressed: onRetry, child: Text(l.retry)),
          ],
        ),
      ),
    );
  }
}
