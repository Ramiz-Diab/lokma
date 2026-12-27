import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lokma/core/avoid.dart';
import 'package:lokma/core/format.dart';
import 'package:lokma/core/theme.dart';
import 'package:lokma/core/widgets.dart';
import 'package:lokma/data/cart.dart';
import 'package:lokma/l10n/app_localizations.dart';
import 'package:lokma/features/f2_cart_checkout/cart_provider.dart';
import 'package:lokma/features/menu/widgets/dish_image.dart';

class LineRow extends ConsumerWidget {
  final CartLine line;
  const LineRow({super.key, required this.line});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final d = line.dish;
    final flag = avoidFlag(d, ref.watch(avoidProvider), l);
    final cart = ref.read(cartProvider.notifier);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          DishImage(path: d.photoPath, width: 60, height: 60, radius: 12),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  d.name,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  formatShekels(d.priceAgorot),
                  style: const TextStyle(
                    fontSize: 12,
                    color: LokmaColors.muted,
                  ),
                ),
                if (flag != null) FlagLine(text: flag.text, warn: flag.warn),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                formatShekels(line.lineAgorot),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Container(
                decoration: BoxDecoration(
                  border: Border.all(color: LokmaColors.line),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: l.oneLess,
                      visualDensity: VisualDensity.compact,
                      icon: Icon(
                        line.qty == 1 ? Icons.delete_outline : Icons.remove,
                        size: 18,
                      ),
                      onPressed: () => cart.setQty(d.id, line.qty - 1),
                    ),
                    Text(
                      '${line.qty}',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    IconButton(
                      tooltip: l.oneMore,
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.add, size: 18),
                      onPressed: line.qty < line.maxQty
                          ? () => cart.setQty(d.id, line.qty + 1)
                          : null,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
