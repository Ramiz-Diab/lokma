import 'package:flutter/material.dart';
import 'package:lokma/core/theme.dart';
import 'package:lokma/l10n/app_localizations.dart';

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
