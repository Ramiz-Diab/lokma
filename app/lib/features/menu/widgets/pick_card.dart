import 'package:flutter/material.dart';
import 'package:lokma/core/format.dart';
import 'package:lokma/core/theme.dart';
import 'package:lokma/core/widgets.dart';
import 'package:lokma/data/orders.dart';
import 'package:lokma/l10n/app_localizations.dart';
import 'package:lokma/features/menu/widgets/dish_image.dart';
import 'package:lokma/features/menu/widgets/add_button.dart';

/// A card in the "AI picked these for you" grid.
class PickCard extends StatelessWidget {
  final MenuItem item;
  final String? reason;
  final ({String text, bool warn})? flag;
  final VoidCallback onTap;
  final VoidCallback? onAdd;
  const PickCard({
    super.key,
    required this.item,
    required this.onTap,
    this.reason,
    this.flag,
    this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    final d = item.dish;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: LokmaColors.cardShadow,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DishImage(path: d.photoPath, height: 104, radius: 0),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        d.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          height: 1.3,
                        ),
                      ),
                      Text(
                        item.kitchen.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: LokmaColors.muted,
                        ),
                      ),
                      const SizedBox(height: 3),
                      if (flag != null)
                        FlagLine(text: flag!.text, warn: flag!.warn)
                      else if (reason != null && reason!.isNotEmpty)
                        Text(
                          reason!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: LokmaColors.accentDeep,
                          ),
                        ),
                      const Spacer(),
                      // The button moves below the price when both don't fit.
                      SizedBox(
                        width: double.infinity,
                        child: Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              formatShekels(d.priceAgorot),
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            if (onAdd != null)
                              AddButton(
                                tooltip: AppLocalizations.of(context)
                                    .addToCart(formatShekels(d.priceAgorot)),
                                onPressed: onAdd,
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
