import 'package:flutter/material.dart';

import 'theme.dart';

/// The AI mark used everywhere AI did something (a product requirement).
const aiIcon = Icons.auto_awesome;

/// Marks anything produced by AI, so the AI is visible to users.
class AiBadge extends StatelessWidget {
  final String label;
  const AiBadge({super.key, this.label = 'AI'});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: LokmaColors.aiTint,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(aiIcon, size: 12, color: LokmaColors.aiInk),
          const SizedBox(width: 3),
          Text(
            label,
            style: const TextStyle(
              color: LokmaColors.aiInk,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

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

/// A big screen title, as in the design (26-28px, heavy).
class ScreenTitle extends StatelessWidget {
  final String text;
  final double size;
  const ScreenTitle(this.text, {super.key, this.size = 26});

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(
      fontSize: size,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.4,
      height: 1.2,
    ),
  );
}

/// A section heading, optionally led by the AI mark.
class SectionTitle extends StatelessWidget {
  final String text;
  final bool ai;
  const SectionTitle(this.text, {super.key, this.ai = false});

  @override
  Widget build(BuildContext context) => Row(
    children: [
      if (ai) ...[
        const Icon(aiIcon, size: 18, color: LokmaColors.accent),
        const SizedBox(width: 6),
      ],
      Flexible(
        child: Text(
          text,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
      ),
    ],
  );
}

/// White card with the design's soft shadow.
class SoftCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final double radius;
  const SoftCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.onTap,
    this.radius = 16,
  });

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: r,
        boxShadow: LokmaColors.cardShadow,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: r,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Green "checked" or red "careful" note from the AI.
/// A friendly hint in the warm tint (no AI badge: nothing was generated).
class TipNote extends StatelessWidget {
  final String text;
  const TipNote({super.key, required this.text});

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(
      color: LokmaColors.aiTintSoft,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(
          Icons.lightbulb_outline,
          size: 18,
          color: LokmaColors.accentDeep,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 13,
              height: 1.4,
              color: LokmaColors.aiInk,
            ),
          ),
        ),
      ],
    ),
  );
}

class AiNote extends StatelessWidget {
  final String text;
  final bool warn;
  final Widget? action;
  const AiNote({
    super.key,
    required this.text,
    required this.warn,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final fg = warn ? LokmaColors.warnInk : LokmaColors.safeInk;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: warn ? LokmaColors.warnTint : LokmaColors.safeTint,
        borderRadius: BorderRadius.circular(16),
        border: warn ? Border.all(color: LokmaColors.warnLine) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                warn ? Icons.warning_amber_rounded : Icons.check_rounded,
                size: 20,
                color: fg,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  text,
                  style: TextStyle(
                    color: fg,
                    fontSize: 14,
                    height: 1.4,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          if (action != null) ...[const SizedBox(height: 10), action!],
        ],
      ),
    );
  }
}

/// Small coloured AI verdict line under a dish ("AI: safe for you, no nuts").
class FlagLine extends StatelessWidget {
  final String text;
  final bool warn;
  const FlagLine({super.key, required this.text, required this.warn});

  @override
  Widget build(BuildContext context) => Text(
    text,
    maxLines: 2,
    overflow: TextOverflow.ellipsis,
    style: TextStyle(
      fontSize: 11.5,
      fontWeight: FontWeight.w600,
      color: warn ? LokmaColors.warn : LokmaColors.safe,
    ),
  );
}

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

/// Full-width primary button with a busy state.
class BusyButton extends StatelessWidget {
  final String label;
  final bool busy;
  final VoidCallback? onPressed;
  const BusyButton({
    super.key,
    required this.label,
    required this.busy,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: FilledButton(
        onPressed: busy ? null : onPressed,
        child: busy
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: Colors.white,
                ),
              )
            : Text(label),
      ),
    );
  }
}

void showSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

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
