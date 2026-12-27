import 'package:flutter/material.dart';
import 'package:lokma/core/theme.dart';

/// The AI mark used everywhere AI did something (a product requirement).
const aiIcon = Icons.auto_awesome;

/// Marks anything produced by AI, so the AI is visible to users.
class AiBadge extends StatelessWidget {
  final String label;
  const AiBadge({super.key, this.label = 'AI'});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: LokmaColors.aiTint,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(aiIcon, size: 12, color: LokmaColors.aiInk),
          const SizedBox(width: 3),
          Text(
            label,
            style: const TextStyle(
              color: LokmaColors.aiInk,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
