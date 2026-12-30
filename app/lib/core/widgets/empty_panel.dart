import 'package:flutter/material.dart';

/// Empty state in a grey panel with an optional call to action.
class EmptyPanel extends StatelessWidget {
  final String text;
  final String? cta;
  final VoidCallback? onCta;
  const EmptyPanel({super.key, required this.text, this.cta, this.onCta});

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
    decoration: BoxDecoration(
      color: const Color(0xFFF6F6F6),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 15, color: Color(0xFF3D3D3D)),
        ),
        if (cta != null) ...[
          const SizedBox(height: 12),
          FilledButton(onPressed: onCta, child: Text(cta!)),
        ],
      ],
    ),
  );
}
