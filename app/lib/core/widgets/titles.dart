import 'package:flutter/material.dart';
import 'package:lokma/core/theme.dart';
import 'package:lokma/core/widgets/ai_badge.dart';

/// A big screen title, as in the design (26-28px, heavy).
class ScreenTitle extends StatelessWidget {
  final String text;
  final double size;
  const ScreenTitle(this.text, {super.key, this.size = 26});

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(
      fontSize: size,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.4,
      height: 1.2,
    ),
  );
}

/// A section heading, optionally led by the AI mark.
class SectionTitle extends StatelessWidget {
  final String text;
  final bool ai;
  const SectionTitle(this.text, {super.key, this.ai = false});

  @override
  Widget build(BuildContext context) => Row(
    children: [
      if (ai) ...[
        const Icon(aiIcon, size: 18, color: LokmaColors.accent),
        const SizedBox(width: 6),
      ],
      Flexible(
        child: Text(
          text,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
      ),
    ],
  );
}
