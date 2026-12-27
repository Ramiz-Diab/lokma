import 'package:flutter/material.dart';
import 'package:lokma/core/theme.dart';

/// The round black "+" from the design: adds one portion to the cart.
class AddButton extends StatelessWidget {
  final String tooltip;
  final VoidCallback? onPressed;
  const AddButton({super.key, required this.tooltip, this.onPressed});

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 44,
    height: 44,
    child: Center(
      child: IconButton.filled(
        tooltip: tooltip,
        style: IconButton.styleFrom(
          backgroundColor: LokmaColors.ink,
          foregroundColor: Colors.white,
          minimumSize: const Size(34, 34),
          fixedSize: const Size(34, 34),
          padding: EdgeInsets.zero,
        ),
        icon: const Icon(Icons.add, size: 18),
        onPressed: onPressed,
      ),
    ),
  );
}
