import 'package:flutter/material.dart';

import 'package:lokma/l10n/app_localizations.dart';

/// Asks a yes/no question. True only when the user taps [confirmLabel].
Future<bool> confirmDialog(
  BuildContext context, {
  String? title,
  String? message,
  required String confirmLabel,
}) async {
  final l = AppLocalizations.of(context);
  final yes = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: title == null ? null : Text(title),
      content: message == null ? null : Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c, false),
          child: Text(l.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(c, true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return yes ?? false;
}
