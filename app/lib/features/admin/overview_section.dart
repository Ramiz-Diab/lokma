import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lokma/core/theme.dart';
import 'package:lokma/l10n/app_localizations.dart';
import 'package:lokma/features/admin/admin_providers.dart';
import 'package:lokma/features/admin/widgets/admin_async.dart';

class Overview extends ConsumerWidget {
  const Overview({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return RefreshIndicator(
      onRefresh: () => ref.refresh(overviewProvider.future),
      child: adminAsync(ref.watch(overviewProvider), l, (o) {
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
