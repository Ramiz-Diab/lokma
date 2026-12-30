import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lokma/core/avoid.dart';
import 'package:lokma/core/format.dart';
import 'package:lokma/core/theme.dart';
import 'package:lokma/core/widgets.dart';
import 'package:lokma/data/orders.dart';
import 'package:lokma/l10n/app_localizations.dart';
import 'package:lokma/features/menu/widgets/dish_image.dart';
import 'package:lokma/features/menu/widgets/portions_badge.dart';
import 'package:lokma/features/menu/widgets/rating_text.dart';
import 'package:lokma/features/menu/widgets/add_button.dart';

/// A dish in the menu list: photo on the side, name, kitchen, AI verdict, price.
class MenuDishCard extends ConsumerWidget {
  final MenuItem item;
  final DateTime day;
  final VoidCallback onTap;
  final VoidCallback? onAdd;
  const MenuDishCard({
    super.key,
    required this.item,
    required this.day,
    required this.onTap,
    this.onAdd,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final d = item.dish;
    final k = item.kitchen;
    final left = d.dayOf(day)?.portionsLeft ?? 0;
    final flag = avoidFlag(d, ref.watch(avoidProvider), l);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: LokmaColors.panel,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 120),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Opacity(
                    opacity: left == 0 ? 0.45 : 1,
                    child: DishImage(path: d.photoPath, width: 112, radius: 0),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        14,
                        12,
                        12,
                        10,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            d.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              height: 1.3,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  '${k.name} · ${k.town}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: LokmaColors.muted,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              RatingText(
                                avg: k.ratingAvg,
                                count: k.ratingCount,
                              ),
                            ],
                          ),
                          if (flag != null) ...[
                            const SizedBox(height: 4),
                            FlagLine(text: flag.text, warn: flag.warn),
                          ],
                          const Spacer(),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Text(
                                left == 0
                                    ? l.soldOut
                                    : formatShekels(d.priceAgorot),
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: left == 0
                                      ? LokmaColors.subtle
                                      : LokmaColors.accentDeep,
                                ),
                              ),
                              const Spacer(),
                              if (left > 0) PortionsBadge(left: left),
                              if (left > 0 && onAdd != null) ...[
                                const SizedBox(width: 4),
                                AddButton(
                                  tooltip: l.addToCart(
                                    formatShekels(d.priceAgorot),
                                  ),
                                  onPressed: onAdd,
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
