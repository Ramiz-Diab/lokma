import 'package:flutter/material.dart';
import 'package:lokma/core/theme.dart';

/// The app's wordmark: a bowl mark and the name with the accent on its first letter.
class LokmaLogo extends StatelessWidget {
  final String name;
  final double size;
  const LokmaLogo({super.key, required this.name, this.size = 24});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.ramen_dining_outlined,
          color: LokmaColors.accent,
          size: size + 4,
        ),
        const SizedBox(width: 6),
        Text(
          name,
          style: TextStyle(
            fontSize: size,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
            color: LokmaColors.ink,
          ),
        ),
      ],
    );
  }
}
