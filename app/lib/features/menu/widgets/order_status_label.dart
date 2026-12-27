import 'package:flutter/material.dart';
import 'package:lokma/core/theme.dart';
import 'package:lokma/data/orders.dart';
import 'package:lokma/l10n/app_localizations.dart';

extension OrderStatusLabel on OrderStatus {
  String label(AppLocalizations l) => switch (this) {
    OrderStatus.sent => l.status_sent,
    OrderStatus.accepted => l.status_accepted,
    OrderStatus.rejected => l.status_rejected,
    OrderStatus.ready => l.status_ready,
    OrderStatus.pickedUp => l.status_picked_up,
    OrderStatus.cancelled => l.status_cancelled,
  };

  Color get color => switch (this) {
    OrderStatus.sent => LokmaColors.accentDeep,
    OrderStatus.accepted || OrderStatus.ready => LokmaColors.safe,
    OrderStatus.pickedUp => LokmaColors.muted,
    OrderStatus.rejected || OrderStatus.cancelled => LokmaColors.warn,
  };
}
