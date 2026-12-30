import 'package:flutter/material.dart';
import 'package:lokma/core/theme.dart';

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
