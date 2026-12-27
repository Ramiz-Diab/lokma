import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lokma/core/errors.dart';
import 'package:lokma/core/theme.dart';
import 'package:lokma/core/widgets.dart';
import 'package:lokma/data/admin.dart';
import 'package:lokma/data/models.dart';
import 'package:lokma/l10n/app_localizations.dart';
import 'package:lokma/features/admin/report_sheet.dart';
import 'package:lokma/features/admin/admin_providers.dart';
import 'package:lokma/features/admin/widgets/admin_async.dart';

class Kitchens extends ConsumerWidget {
  const Kitchens({super.key});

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
      ref.invalidate(kitchensProvider);
      ref.invalidate(overviewProvider);
    } catch (e) {
      if (context.mounted) showSnack(context, friendlyError(e, l));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return RefreshIndicator(
      onRefresh: () => ref.refresh(kitchensProvider.future),
      child: adminAsync(ref.watch(kitchensProvider), l, (list) {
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
