import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/errors.dart';
import '../../core/format.dart';
import '../../core/providers.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/admin.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import 'report_sheet.dart';

final _overviewProvider = FutureProvider.autoDispose<AdminOverview>(
  (ref) => ref.watch(adminRepositoryProvider).overview(),
);
final _kitchensProvider = FutureProvider.autoDispose<List<AdminKitchen>>(
  (ref) => ref.watch(adminRepositoryProvider).kitchens(),
);

class _ShowResolved extends Notifier<bool> {
  @override
  bool build() => false;
  void toggle() => state = !state;
}

final _showResolvedProvider = NotifierProvider<_ShowResolved, bool>(
  _ShowResolved.new,
);
final _reportsProvider = FutureProvider.autoDispose<List<ProblemReport>>(
  (ref) => ref
      .watch(adminRepositoryProvider)
      .reports(includeResolved: ref.watch(_showResolvedProvider)),
);

/// Admin web panel: overview, kitchen approval, reports, monthly statements.
/// Access is enforced by the database (is_admin); this screen only hides the UI.
class AdminScreen extends ConsumerWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final profile = ref.watch(myProfileProvider);
    if (profile.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (profile.value?.isAdmin != true) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(l.adminOnly)),
      );
    }
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l.adminPanel),
          bottom: TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: l.adminOverview),
              Tab(text: l.adminKitchens),
              Tab(text: l.adminReports),
              Tab(text: l.adminStatements),
            ],
          ),
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1000),
            child: const TabBarView(
              children: [_Overview(), _Kitchens(), _Reports(), _Statement()],
            ),
          ),
        ),
      ),
    );
  }
}

Widget _async<T>(
  AsyncValue<T> v,
  AppLocalizations l,
  Widget Function(T) data,
) => v.when(
  loading: () => const Center(child: CircularProgressIndicator()),
  error: (e, _) => Center(child: Text(friendlyError(e, l))),
  data: data,
);

class _Overview extends ConsumerWidget {
  const _Overview();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return RefreshIndicator(
      onRefresh: () => ref.refresh(_overviewProvider.future),
      child: _async(ref.watch(_overviewProvider), l, (o) {
        final tiles = [
          (
            l.statPending,
            o.pendingKitchens,
            o.pendingKitchens > 0 ? LokmaColors.terracotta : LokmaColors.ink,
          ),
          (l.statApproved, o.approvedKitchens, LokmaColors.olive),
          (l.statOrdersToday, o.ordersToday, LokmaColors.ink),
          (l.statOpenOrders, o.openOrders, LokmaColors.ink),
          (
            l.statOpenReports,
            o.openReports,
            o.openReports > 0 ? LokmaColors.terracotta : LokmaColors.ink,
          ),
          (l.statCustomers, o.customers, LokmaColors.ink),
        ];
        return GridView.extent(
          padding: const EdgeInsets.all(16),
          maxCrossAxisExtent: 220,
          childAspectRatio: 1.6,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          children: tiles
              .map(
                (t) => Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '${t.$2}',
                          style: TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w900,
                            color: t.$3,
                          ),
                        ),
                        Text(
                          t.$1,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: LokmaColors.muted),
                        ),
                      ],
                    ),
                  ),
                ),
              )
              .toList(),
        );
      }),
    );
  }
}

class _Kitchens extends ConsumerWidget {
  const _Kitchens();

  Future<void> _set(
    BuildContext context,
    WidgetRef ref,
    AdminKitchen k,
    KitchenStatus s,
  ) async {
    final l = AppLocalizations.of(context);
    if (s == KitchenStatus.suspended) {
      final yes = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          content: Text(l.suspendConfirm),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(l.no),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(l.yes),
            ),
          ],
        ),
      );
      if (yes != true) return;
    }
    try {
      await ref.read(adminRepositoryProvider).setKitchenStatus(k.kitchen.id, s);
      ref.invalidate(_kitchensProvider);
      ref.invalidate(_overviewProvider);
    } catch (e) {
      if (context.mounted) showSnack(context, friendlyError(e, l));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return RefreshIndicator(
      onRefresh: () => ref.refresh(_kitchensProvider.future),
      child: _async(ref.watch(_kitchensProvider), l, (list) {
        final sorted = [...list]
          ..sort(
            (a, b) => a.kitchen.status.index.compareTo(b.kitchen.status.index),
          );
        return ListView(
          padding: const EdgeInsets.all(16),
          children: sorted.map((k) {
            final (label, color) = switch (k.kitchen.status) {
              KitchenStatus.pending => (
                l.kitchenStatusPending,
                const Color(0xFFC2410C),
              ),
              KitchenStatus.approved => (
                l.kitchenStatusApproved,
                LokmaColors.olive,
              ),
              KitchenStatus.suspended => (
                l.kitchenStatusSuspended,
                LokmaColors.terracotta,
              ),
            };
            return Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${k.kitchen.name} · ${k.kitchen.town}',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                        Chip(
                          label: ChipText(
                            label,
                            style: TextStyle(color: color),
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                      ],
                    ),
                    if (k.kitchen.bio.isNotEmpty) Text(k.kitchen.bio),
                    Text(
                      '${l.privateAddress}: ${k.address ?? '—'} · ${l.myDishes}: ${k.dishCount}'
                      '${k.kitchen.ratingCount > 0 ? ' · ★ ${k.kitchen.ratingAvg.toStringAsFixed(1)} (${k.kitchen.ratingCount})' : ''}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: LokmaColors.muted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        if (k.kitchen.status != KitchenStatus.approved)
                          FilledButton(
                            onPressed: () =>
                                _set(context, ref, k, KitchenStatus.approved),
                            child: Text(
                              k.kitchen.status == KitchenStatus.pending
                                  ? l.approve
                                  : l.reactivate,
                            ),
                          ),
                        if (k.kitchen.status != KitchenStatus.suspended)
                          OutlinedButton(
                            onPressed: () =>
                                _set(context, ref, k, KitchenStatus.suspended),
                            child: Text(l.suspend),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        );
      }),
    );
  }
}

class _Reports extends ConsumerWidget {
  const _Reports();

  Future<void> _resolve(
    BuildContext context,
    WidgetRef ref,
    ProblemReport r,
  ) async {
    final l = AppLocalizations.of(context);
    final c = TextEditingController();
    final note = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.resolve),
        content: TextField(
          controller: c,
          maxLines: 3,
          decoration: InputDecoration(hintText: l.resolveNote),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, c.text),
            child: Text(l.resolve),
          ),
        ],
      ),
    );
    c.dispose();
    if (note == null) return;
    try {
      await ref.read(adminRepositoryProvider).resolve(r.id, note);
      ref.invalidate(_reportsProvider);
      ref.invalidate(_overviewProvider);
    } catch (e) {
      if (context.mounted) showSnack(context, friendlyError(e, l));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final showResolved = ref.watch(_showResolvedProvider);
    return RefreshIndicator(
      onRefresh: () => ref.refresh(_reportsProvider.future),
      child: _async(ref.watch(_reportsProvider), l, (list) {
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: showResolved,
              onChanged: (_) =>
                  ref.read(_showResolvedProvider.notifier).toggle(),
              title: Text(l.showResolved),
            ),
            if (list.isEmpty)
              Padding(
                padding: const EdgeInsets.all(32),
                child: Center(child: Text(l.noReports)),
              ),
            ...list.map(
              (r) => Card(
                child: ListTile(
                  isThreeLine: true,
                  leading: Icon(
                    r.reason == ReportReason.allergy
                        ? Icons.warning_amber_rounded
                        : Icons.flag_outlined,
                    color: r.reason == ReportReason.allergy
                        ? LokmaColors.terracotta
                        : LokmaColors.muted,
                  ),
                  title: Text('${r.reason.label(l)} · ${r.kitchenName ?? ''}'),
                  subtitle: Text(
                    [
                      if (r.orderNumber != null) l.orderRef(r.orderNumber!),
                      DateFormat.yMMMd(l.localeName)
                          .add_Hm()
                          .format(r.createdAt.toLocal()),
                      if (r.body.isNotEmpty) r.body,
                      if (r.resolved && r.adminNote.isNotEmpty)
                        '✓ ${r.adminNote}',
                    ].join('\n'),
                  ),
                  trailing: r.resolved
                      ? Text(
                          l.resolved,
                          style: const TextStyle(color: LokmaColors.olive),
                        )
                      : TextButton(
                          onPressed: () => _resolve(context, ref, r),
                          child: Text(l.resolve),
                        ),
                ),
              ),
            ),
          ],
        );
      }),
    );
  }
}

class _Statement extends ConsumerStatefulWidget {
  const _Statement();

  @override
  ConsumerState<_Statement> createState() => _StatementState();
}

class _StatementState extends ConsumerState<_Statement> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  final _rate = TextEditingController(text: '0');
  Future<List<StatementRow>>? _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _rate.dispose();
    super.dispose();
  }

  void _load() {
    final pct = double.tryParse(asciiDigits(_rate.text)) ?? 0;
    final bps = (pct * 100).round().clamp(0, 3000);
    setState(
      () => _future = ref
          .read(adminRepositoryProvider)
          .statement(_month, feeBps: bps),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final months = List.generate(
      12,
      (i) => DateTime(DateTime.now().year, DateTime.now().month - i),
    );
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            DropdownButton<DateTime>(
              value: _month,
              items: months
                  .map(
                    (m) => DropdownMenuItem(
                      value: m,
                      child: Text(DateFormat.yMMMM(l.localeName).format(m)),
                    ),
                  )
                  .toList(),
              onChanged: (m) {
                if (m == null) return;
                _month = m;
                _load();
              },
            ),
            SizedBox(
              width: 140,
              child: TextField(
                controller: _rate,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.٠-٩]')),
                ],
                decoration: InputDecoration(
                  labelText: l.feeRate,
                  isDense: true,
                ),
                onSubmitted: (_) => _load(),
              ),
            ),
            IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
          ],
        ),
        const SizedBox(height: 12),
        FutureBuilder<List<StatementRow>>(
          future: _future,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            if (snap.hasError) return Text(friendlyError(snap.error!, l));
            final rows = snap.data ?? const [];
            if (rows.isEmpty) {
              return Padding(
                padding: const EdgeInsets.all(32),
                child: Center(child: Text(l.noStatement)),
              );
            }
            final totalGross = rows.fold<int>(0, (s, r) => s + r.grossAgorot);
            final totalFee = rows.fold<int>(0, (s, r) => s + r.feeAgorot);
            final totalOrders = rows.fold<int>(
              0,
              (s, r) => s + r.completedOrders,
            );
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columns: [
                  DataColumn(label: Text(l.adminKitchens)),
                  DataColumn(label: Text(l.completedOrders), numeric: true),
                  DataColumn(label: Text(l.gross), numeric: true),
                  DataColumn(label: Text(l.fee), numeric: true),
                  DataColumn(label: Text(l.declinedShort), numeric: true),
                  DataColumn(label: Text(l.noShowsShort), numeric: true),
                ],
                rows: [
                  ...rows.map(
                    (r) => DataRow(
                      cells: [
                        DataCell(Text('${r.kitchenName} · ${r.town}')),
                        DataCell(Text('${r.completedOrders}')),
                        DataCell(Text(formatShekels(r.grossAgorot))),
                        DataCell(Text(formatShekels(r.feeAgorot))),
                        DataCell(Text('${r.declined}')),
                        DataCell(Text('${r.noShows}')),
                      ],
                    ),
                  ),
                  DataRow(
                    cells: [
                      DataCell(
                        Text(
                          l.totals,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                      DataCell(
                        Text(
                          '$totalOrders',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                      DataCell(
                        Text(
                          formatShekels(totalGross),
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                      DataCell(
                        Text(
                          formatShekels(totalFee),
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                      const DataCell(Text('')),
                      const DataCell(Text('')),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}
