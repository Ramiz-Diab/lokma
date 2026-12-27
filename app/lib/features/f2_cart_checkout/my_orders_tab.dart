import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lokma/core/errors.dart';
import 'package:lokma/core/format.dart';
import 'package:lokma/core/theme.dart';
import 'package:lokma/core/widgets.dart';
import 'package:lokma/l10n/app_localizations.dart';
import 'package:lokma/features/menu/menu_providers.dart';
import 'package:lokma/features/menu/widgets/order_status_label.dart';

class MyOrdersTab extends ConsumerWidget {
  const MyOrdersTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(myOrdersProvider);
    return RefreshIndicator(
      onRefresh: () => ref.refresh(myOrdersProvider.future),
      child: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ListView(
          children: [
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(friendlyError(e, l)),
            ),
          ],
        ),
        data: (orders) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
          children: [
            ScreenTitle(l.tabOrders),
            const SizedBox(height: 16),
            if (orders.isEmpty)
              EmptyPanel(text: l.noOrdersYet)
            else
              for (final o in orders)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: SoftCard(
                    radius: 18,
                    onTap: () => context.push('/order/${o.id}'),
                    child: Row(
                      children: [
                        const CircleAvatar(
                          radius: 22,
                          backgroundColor: LokmaColors.aiTint,
                          child: Icon(
                            Icons.ramen_dining_outlined,
                            color: LokmaColors.aiInk,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                o.kitchenName ?? '',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                o.items
                                    .map((i) => '${i.qty}× ${i.dishName}')
                                    .join('، '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: LokmaColors.muted,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${o.status.label(l)} · ${DateFormat.MMMEd(l.localeName).format(o.forDay)}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: o.status.color,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          formatShekels(o.totalAgorot),
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
