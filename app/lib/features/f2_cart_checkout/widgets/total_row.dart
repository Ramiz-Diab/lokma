import 'package:flutter/material.dart';
import 'package:lokma/core/theme.dart';

class TotalRow extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;
  const TotalRow(this.label, this.value, {super.key, this.bold = false});

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: bold ? 18 : 14,
      fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
      color: bold ? LokmaColors.ink : LokmaColors.muted,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Text(value, style: style),
        ],
      ),
    );
  }
}
