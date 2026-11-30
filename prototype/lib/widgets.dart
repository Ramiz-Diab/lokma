import 'package:flutter/material.dart';

import 'app_state.dart';
import 'models.dart';
import 'theme.dart';

/// شارة الـAI: كل إشي بيعمله الذكاء الاصطناعي بيبين معه هالشارة
class AiBadge extends StatelessWidget {
  final String label;
  const AiBadge({super.key, this.label = 'AI'});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        gradient: LokmaColors.aiGradient,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('✨', style: TextStyle(fontSize: 11)),
          const SizedBox(width: 3),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// لوحة بنفسجية لأي نتيجة من الـAI
class AiPanel extends StatelessWidget {
  final String title;
  final Widget child;
  const AiPanel({super.key, required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: LokmaColors.aiTint,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: LokmaColors.aiPurple.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const AiBadge(),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: LokmaColors.aiPurple,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

class DishThumb extends StatelessWidget {
  final Dish dish;
  final double size;
  const DishThumb({super.key, required this.dish, this.size = 84});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: dish.color,
        borderRadius: BorderRadius.circular(16),
      ),
      alignment: Alignment.center,
      child: Text(dish.emoji, style: TextStyle(fontSize: size * 0.5)),
    );
  }
}

class PortionsBadge extends StatelessWidget {
  final Dish dish;
  const PortionsBadge({super.key, required this.dish});

  @override
  Widget build(BuildContext context) {
    final left = dish.portionsLeft;
    final (text, color) = left == 0
        ? ('خلص لليوم', Colors.grey)
        : left <= 3
        ? ('ضل $left بس!', LokmaColors.terracotta)
        : ('متوفّر $left', LokmaColors.olive);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class DishCard extends StatelessWidget {
  final Dish dish;
  final List<String>? reasons;
  final VoidCallback onTap;
  const DishCard({
    super.key,
    required this.dish,
    required this.onTap,
    this.reasons,
  });

  @override
  Widget build(BuildContext context) {
    final k = AppState.instance.kitchenOf(dish);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DishThumb(dish: dish),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      dish.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${k.name} · ${k.town} · ${k.distanceKm} كم · ⭐ ${k.rating}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: LokmaColors.muted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Text(
                          '${dish.price} ₪',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: LokmaColors.terracotta,
                          ),
                        ),
                        const Spacer(),
                        PortionsBadge(dish: dish),
                      ],
                    ),
                    if (reasons != null && reasons!.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: reasons!
                            .map(
                              (r) => Text(
                                r,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: LokmaColors.aiPurple,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class PrototypeBanner extends StatelessWidget {
  const PrototypeBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF1C9),
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Text(
        'نموذج أولي للعرض · كل البيانات وهمية',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 12, color: Color(0xFF7A5B00)),
      ),
    );
  }
}
