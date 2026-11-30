import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/providers.dart';
import '../../core/theme.dart';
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
    return Container(
      height: height,
      width: width,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: const Color(0xFFFCE3C8),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: url == null
          ? Center(
              child: Text(
                '🍲',
                style: TextStyle(fontSize: (height ?? 60) * 0.45),
              ),
            )
          : Image.network(
              url,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const Center(child: Text('🍲')),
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
        ? (l.soldOut, Colors.grey)
        : left <= 3
        ? (l.onlyLeft(left), LokmaColors.terracotta)
        : (l.available(left), LokmaColors.olive);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class MenuDishCard extends StatelessWidget {
  final MenuItem item;
  final DateTime day;
  final VoidCallback onTap;
  const MenuDishCard({
    super.key,
    required this.item,
    required this.day,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final d = item.dish;
    final k = item.kitchen;
    final left = d.dayOf(day)?.portionsLeft ?? 0;
    return Opacity(
      opacity: left == 0 ? 0.55 : 1,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DishImage(path: d.photoPath, height: 84, width: 84),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        d.name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${k.name} · ${k.town}'
                        '${k.ratingCount > 0 ? ' · ⭐ ${k.ratingAvg.toStringAsFixed(1)}' : ''}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: LokmaColors.muted,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Text(
                            formatShekels(d.priceAgorot),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: LokmaColors.terracotta,
                            ),
                          ),
                          const Spacer(),
                          PortionsBadge(left: left),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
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
    OrderStatus.sent => const Color(0xFFB7791F),
    OrderStatus.accepted || OrderStatus.ready => LokmaColors.olive,
    OrderStatus.pickedUp => LokmaColors.muted,
    OrderStatus.rejected || OrderStatus.cancelled => LokmaColors.terracotta,
  };
}
