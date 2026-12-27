import 'package:flutter/material.dart';
import 'package:lokma/core/theme.dart';

/// Green "checked" or red "careful" note from the AI.
/// A friendly hint in the warm tint (no AI badge: nothing was generated).
class TipNote extends StatelessWidget {
  final String text;
  const TipNote({super.key, required this.text});

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(
      color: LokmaColors.aiTintSoft,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(
          Icons.lightbulb_outline,
          size: 18,
          color: LokmaColors.accentDeep,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 13,
              height: 1.4,
              color: LokmaColors.aiInk,
            ),
          ),
        ),
      ],
    ),
  );
}

class AiNote extends StatelessWidget {
  final String text;
  final bool warn;
  final Widget? action;
  const AiNote({
    super.key,
    required this.text,
    required this.warn,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final fg = warn ? LokmaColors.warnInk : LokmaColors.safeInk;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: warn ? LokmaColors.warnTint : LokmaColors.safeTint,
        borderRadius: BorderRadius.circular(16),
        border: warn ? Border.all(color: LokmaColors.warnLine) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                warn ? Icons.warning_amber_rounded : Icons.check_rounded,
                size: 20,
                color: fg,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  text,
                  style: TextStyle(
                    color: fg,
                    fontSize: 14,
                    height: 1.4,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          if (action != null) ...[const SizedBox(height: 10), action!],
        ],
      ),
    );
  }
}

/// Small coloured AI verdict line under a dish ("AI: safe for you, no nuts").
class FlagLine extends StatelessWidget {
  final String text;
  final bool warn;
  const FlagLine({super.key, required this.text, required this.warn});

  @override
  Widget build(BuildContext context) => Text(
    text,
    maxLines: 2,
    overflow: TextOverflow.ellipsis,
    style: TextStyle(
      fontSize: 11.5,
      fontWeight: FontWeight.w600,
      color: warn ? LokmaColors.warn : LokmaColors.safe,
    ),
  );
}
