import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/avoid.dart';
import '../../core/format.dart';
import '../../core/providers.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/orders.dart';
import '../../l10n/app_localizations.dart';

class DishImage extends ConsumerWidget {
  final String? path;
  final double? height;
  final double? width;
  final double radius;
  const DishImage({
    super.key,
    this.path,
    this.height,
    this.width,
    this.radius = 16,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final url = path == null
        ? null
        : ref
              .watch(supabaseProvider)
              .storage
              .from('photos')
              .getPublicUrl(path!);
    final placeholder = Center(
      child: Icon(
        Icons.ramen_dining_outlined,
        color: LokmaColors.aiInk.withValues(alpha: 0.55),
        size: ((height ?? 60) * 0.4).clamp(18, 56).toDouble(),
      ),
    );
    return Container(
      height: height,
      width: width,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: LokmaColors.aiTint,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: url == null
          ? placeholder
          : Image.network(
              url,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => placeholder,
            ),
    );
  }
}

class PortionsBadge extends StatelessWidget {
  final int left;
  const PortionsBadge({super.key, required this.left});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final (text, color) = left <= 0
        ? (l.soldOut, LokmaColors.subtle)
        : left <= 3
        ? (l.onlyLeft(left), LokmaColors.accentDeep)
        : (l.available(left), LokmaColors.safe);
    return Text(
      text,
      style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w700),
    );
  }
}

/// "4.8" with a star, for kitchens that have reviews.
class RatingText extends StatelessWidget {
  final double avg;
  final int count;
  final bool showCount;
  const RatingText({
    super.key,
    required this.avg,
    required this.count,
    this.showCount = false,
  });

  @override
  Widget build(BuildContext context) {
    if (count == 0) return const SizedBox.shrink();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.star_rounded, size: 15, color: LokmaColors.accent),
        const SizedBox(width: 2),
        Text(
          showCount
              ? '${avg.toStringAsFixed(1)} ($count)'
              : avg.toStringAsFixed(1),
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

/// The round black "+" from the design: adds one portion to the cart.
class AddButton extends StatelessWidget {
  final String tooltip;
  final VoidCallback? onPressed;
  const AddButton({super.key, required this.tooltip, this.onPressed});

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 44,
    height: 44,
    child: Center(
      child: IconButton.filled(
        tooltip: tooltip,
        style: IconButton.styleFrom(
          backgroundColor: LokmaColors.ink,
          foregroundColor: Colors.white,
          minimumSize: const Size(34, 34),
          fixedSize: const Size(34, 34),
          padding: EdgeInsets.zero,
        ),
        icon: const Icon(Icons.add, size: 18),
        onPressed: onPressed,
      ),
    ),
  );
}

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
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              formatShekels(d.priceAgorot),
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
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

extension OrderStatusLabel on OrderStatus {
  String label(AppLocalizations l) => switch (this) {
    OrderStatus.sent => l.status_sent,
    OrderStatus.accepted => l.status_accepted,
    OrderStatus.rejected => l.status_rejected,
    OrderStatus.ready => l.status_ready,
    OrderStatus.pickedUp => l.status_picked_up,
    OrderStatus.cancelled => l.status_cancelled,
  };

  Color get color => switch (this) {
    OrderStatus.sent => LokmaColors.accentDeep,
    OrderStatus.accepted || OrderStatus.ready => LokmaColors.safe,
    OrderStatus.pickedUp => LokmaColors.muted,
    OrderStatus.rejected || OrderStatus.cancelled => LokmaColors.warn,
  };
}
