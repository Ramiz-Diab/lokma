import 'package:flutter/material.dart';

import '../app_state.dart';
import '../models.dart';
import '../theme.dart';
import 'chat_screen.dart';

class OrderStatusScreen extends StatelessWidget {
  final Order order;
  const OrderStatusScreen({super.key, required this.order});

  static const _steps = [
    (OrderStatus.sent, 'انبعت الطلب'),
    (OrderStatus.accepted, 'المطبخ قبل الطلب'),
    (OrderStatus.ready, 'الطلب جاهز'),
    (OrderStatus.pickedUp, 'استلمت الطلب'),
  ];

  @override
  Widget build(BuildContext context) {
    final s = AppState.instance;
    final k = s.kitchenOf(order.dish);
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        final o = order;
        final rejected = o.status == OrderStatus.rejected;
        final current = OrderStatus.values.indexOf(o.status);
        return Scaffold(
          appBar: AppBar(title: Text('طلب #${o.id}')),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Text(o.dish.emoji, style: const TextStyle(fontSize: 40)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${o.dish.name} × ${o.qty}',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text('${k.name} · ${o.dayLabel}'),
                            Text(
                              o.delivery ? 'المطبخ بيوصّل' : 'استلام من المطبخ',
                              style: const TextStyle(color: LokmaColors.muted),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '${o.total} ₪',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (rejected)
                Card(
                  color: const Color(0xFFFFE5E0),
                  child: const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'المطبخ اعتذر عن هالطلب. ما انخصم منك إشي، والكمية رجعت للمنيو.',
                      style: TextStyle(height: 1.6),
                    ),
                  ),
                )
              else
                ..._steps.map((step) {
                  final i = OrderStatus.values.indexOf(step.$1);
                  final done = i <= current;
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 15,
                          backgroundColor: done
                              ? LokmaColors.olive
                              : const Color(0xFFE5DDD3),
                          child: Icon(
                            done ? Icons.check : Icons.circle_outlined,
                            size: 16,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          step.$2,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: i == current
                                ? FontWeight.w800
                                : FontWeight.w400,
                            color: done ? LokmaColors.ink : LokmaColors.muted,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              if (!rejected && current >= 1) ...[
                const SizedBox(height: 8),
                Card(
                  child: ListTile(
                    leading: const Icon(
                      Icons.location_on,
                      color: LokmaColors.terracotta,
                    ),
                    title: const Text('عنوان الاستلام'),
                    subtitle: Text(
                      '${k.town}، حي تجريبي، بيت 12\n(بيبين لإلك بس، بعد ما المطبخ قبل)',
                    ),
                    isThreeLine: true,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              OutlinedButton.icon(
                icon: const Icon(Icons.chat_bubble_outline),
                label: Text('احكي مع ${k.name}'),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ChatScreen(kitchen: k, mine: true),
                  ),
                ),
              ),
              if (o.status == OrderStatus.pickedUp) ...[
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        Text(
                          o.rating == null
                              ? 'كيف كان الأكل؟'
                              : 'شكراً على تقييمك! 🌸',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(5, (i) {
                            final filled = (o.rating ?? 0) > i;
                            return IconButton(
                              onPressed: () => s.rate(o, i + 1),
                              icon: Icon(
                                filled ? Icons.star : Icons.star_border,
                                color: LokmaColors.saffron,
                                size: 32,
                              ),
                            );
                          }),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              if (!rejected && o.status != OrderStatus.pickedUp) ...[
                const SizedBox(height: 24),
                TextButton.icon(
                  icon: const Icon(Icons.fast_forward),
                  label: const Text('محاكاة للعرض: الخطوة الجاية'),
                  onPressed: () => s.advance(o),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
