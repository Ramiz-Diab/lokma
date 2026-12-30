import 'package:flutter/material.dart';

/// Chip label that never fades: chips fade overflowing text by default, and
/// Arabic letters can poke a hair past their measured width, which faded the
/// first letter of short words.
class ChipText extends StatelessWidget {
  final String text;
  final TextStyle? style;
  const ChipText(this.text, {super.key, this.style});

  @override
  Widget build(BuildContext context) =>
      Text(text, style: style, softWrap: false, overflow: TextOverflow.visible);
}
