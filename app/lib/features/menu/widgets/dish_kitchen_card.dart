import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:lokma/core/theme.dart';
import 'package:lokma/core/widgets.dart';
import 'package:lokma/data/models.dart';
import 'package:lokma/features/menu/widgets/rating_text.dart';

/// On the dish page: which kitchen cooks it, with its rating. Tap to open the kitchen.
class DishKitchenCard extends StatelessWidget {
  final Kitchen kitchen;
  const DishKitchenCard({super.key, required this.kitchen});

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      key: const Key('dishKitchenCard'),
      padding: const EdgeInsets.fromLTRB(10, 10, 14, 10),
      onTap: () => context.push('/kitchens/${kitchen.id}'),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 22,
            backgroundColor: LokmaColors.aiTint,
            child: Icon(Icons.storefront_outlined, color: LokmaColors.aiInk),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  kitchen.name,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  [
                    kitchen.town,
                    if (kitchen.bio.isNotEmpty) kitchen.bio,
                  ].join(' · '),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: LokmaColors.muted,
                  ),
                ),
              ],
            ),
          ),
          RatingText(
            avg: kitchen.ratingAvg,
            count: kitchen.ratingCount,
            showCount: true,
          ),
        ],
      ),
    );
  }
}
