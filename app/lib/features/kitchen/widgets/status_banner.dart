import 'package:flutter/material.dart';
import 'package:lokma/core/theme.dart';
import 'package:lokma/data/models.dart';
import 'package:lokma/l10n/app_localizations.dart';

class StatusBanner extends StatelessWidget {
  final KitchenStatus status;
  const StatusBanner({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final (text, color, icon) = switch (status) {
      KitchenStatus.pending => (
        l.kitchenPending,
        const Color(0xFFC2410C),
        Icons.hourglass_top,
      ),
      KitchenStatus.approved => (
        l.kitchenApproved,
        LokmaColors.olive,
        Icons.check_circle,
      ),
      KitchenStatus.suspended => (
        l.kitchenSuspended,
        LokmaColors.terracotta,
        Icons.block,
      ),
    };
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: TextStyle(color: color)),
          ),
        ],
      ),
    );
  }
}
