import 'package:flutter/material.dart';

import 'package:lokma/l10n/app_localizations.dart';

/// "Quantity  − 2 +". Never goes below 1 or above what is left ([max]).
class QuantityStepper extends StatelessWidget {
  final int qty;
  final int max;
  final ValueChanged<int> onChanged;
  const QuantityStepper({
    super.key,
    required this.qty,
    required this.max,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Row(
      children: [
        Text(l.quantity, style: const TextStyle(fontWeight: FontWeight.w700)),
        const Spacer(),
        IconButton.filledTonal(
          onPressed: qty > 1 ? () => onChanged(qty - 1) : null,
          icon: const Icon(Icons.remove),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            '$qty',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
        ),
        IconButton.filledTonal(
          onPressed: qty < max ? () => onChanged(qty + 1) : null,
          icon: const Icon(Icons.add),
        ),
      ],
    );
  }
}
