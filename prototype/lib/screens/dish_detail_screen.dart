import 'package:flutter/material.dart';

import '../app_state.dart';
import '../mock_ai.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';
import 'order_status_screen.dart';

class DishDetailScreen extends StatefulWidget {
  final Dish dish;
  const DishDetailScreen({super.key, required this.dish});

  @override
  State<DishDetailScreen> createState() => _DishDetailScreenState();
}

class _DishDetailScreenState extends State<DishDetailScreen> {
  int qty = 1;
  bool tomorrow = false;
  bool delivery = false;

  @override
  void initState() {
    super.initState();
    if (widget.dish.portionsLeft == 0) tomorrow = true;
  }

  void _order() {
    final s = AppState.instance;
    final err = s.placeOrder(
      widget.dish,
      qty,
      tomorrow: tomorrow,
      delivery: delivery,
    );
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      return;
    }
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => OrderStatusScreen(order: s.customerOrders.first),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppState.instance;
    final d = widget.dish;
    final k = s.kitchenOf(d);
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        final left = tomorrow ? d.tomorrowLeft : d.portionsLeft;
        if (qty > left && left > 0) qty = left;
        final total = d.price * qty + (delivery ? Order.deliveryFee : 0);
        return Scaffold(
          appBar: AppBar(title: Text(d.name)),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                height: 180,
                decoration: BoxDecoration(
                  color: d.color,
                  borderRadius: BorderRadius.circular(24),
                ),
                alignment: Alignment.center,
                child: Text(d.emoji, style: const TextStyle(fontSize: 90)),
              ),
              const SizedBox(height: 16),
              Text(
                d.name,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Text(
                    '${d.price} ₪',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: LokmaColors.terracotta,
                    ),
                  ),
                  const Spacer(),
                  PortionsBadge(dish: d),
                ],
              ),
              const SizedBox(height: 10),
              Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: LokmaColors.cream,
                    child: Text(k.emoji, style: const TextStyle(fontSize: 20)),
                  ),
                  title: Text(
                    k.name,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${k.town} · ${k.distanceKm} كم · ⭐ ${k.rating} (${k.reviews} تقييم)\n${k.bio}',
                  ),
                  isThreeLine: true,
                ),
              ),
              const Row(
                children: [
                  Icon(Icons.lock_outline, size: 15, color: LokmaColors.muted),
                  SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      'العنوان الدقيق بيبين بس بعد ما المطبخ يقبل طلبك',
                      style: TextStyle(fontSize: 12, color: LokmaColors.muted),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                d.description,
                style: const TextStyle(fontSize: 15, height: 1.6),
              ),
              const SizedBox(height: 16),
              _AllergenBox(dish: d, kitchen: k),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                icon: const Text('✨'),
                label: const Text('اشرحلي هالطبق'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: LokmaColors.aiPurple,
                ),
                onPressed: () => showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => _ExplainSheet(dish: d, kitchen: k),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'إمتى بدك ياه؟',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              SegmentedButton<bool>(
                segments: [
                  ButtonSegment(
                    value: false,
                    label: Text('اليوم (${d.portionsLeft})'),
                    enabled: d.portionsLeft > 0,
                  ),
                  ButtonSegment(
                    value: true,
                    label: Text('حجز لبكرة (${d.tomorrowLeft})'),
                  ),
                ],
                selected: {tomorrow},
                onSelectionChanged: (v) => setState(() {
                  tomorrow = v.first;
                  qty = 1;
                }),
              ),
              const SizedBox(height: 16),
              const Text(
                'كيف بتستلم؟',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              if (k.delivers)
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(
                      value: false,
                      label: Text('استلام من المطبخ'),
                    ),
                    ButtonSegment(
                      value: true,
                      label: Text('المطبخ بيوصّل (+10 ₪)'),
                    ),
                  ],
                  selected: {delivery},
                  onSelectionChanged: (v) => setState(() => delivery = v.first),
                )
              else
                const Text(
                  'استلام من المطبخ (هالمطبخ ما بيوصّل)',
                  style: TextStyle(color: LokmaColors.muted),
                ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Text(
                    'الكمية',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const Spacer(),
                  IconButton.filledTonal(
                    onPressed: qty > 1 ? () => setState(() => qty--) : null,
                    icon: const Icon(Icons.remove),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      '$qty',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton.filledTonal(
                    // ممنوع نبيع أكتر من الكمية المتوفّرة
                    onPressed: qty < left ? () => setState(() => qty++) : null,
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const Row(
                children: [
                  Icon(
                    Icons.payments_outlined,
                    size: 18,
                    color: LokmaColors.olive,
                  ),
                  SizedBox(width: 6),
                  Text(
                    'الدفع كاش أو Bit وقت الاستلام',
                    style: TextStyle(color: LokmaColors.olive),
                  ),
                ],
              ),
              const SizedBox(height: 24),
            ],
          ),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: SizedBox(
                height: 54,
                child: FilledButton(
                  onPressed: left == 0 ? null : _order,
                  child: Text(left == 0 ? 'خلص' : 'اطلب · $total ₪'),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _AllergenBox extends StatelessWidget {
  final Dish dish;
  final Kitchen kitchen;
  const _AllergenBox({required this.dish, required this.kitchen});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF4DC),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Color(0xFFB7791F)),
              SizedBox(width: 6),
              Text(
                'مسببات الحساسية',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (dish.allergens.isEmpty)
            const Text('ما فيه مسببات حساسية معروفة')
          else
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: dish.allergens
                  .map(
                    (a) => Chip(
                      label: Text(allergenLabels[a]!),
                      backgroundColor: Colors.white,
                      visualDensity: VisualDensity.compact,
                    ),
                  )
                  .toList(),
            ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.verified, size: 16, color: LokmaColors.olive),
              const SizedBox(width: 4),
              Text(
                'أكّدها ${kitchen.cook} بنفسه/ا',
                style: const TextStyle(fontSize: 12, color: LokmaColors.olive),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ExplainSheet extends StatefulWidget {
  final Dish dish;
  final Kitchen kitchen;
  const _ExplainSheet({required this.dish, required this.kitchen});

  @override
  State<_ExplainSheet> createState() => _ExplainSheetState();
}

class _ExplainSheetState extends State<_ExplainSheet> {
  String? text;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 800), () {
      if (!mounted) return;
      setState(() => text = MockAi.explain(widget.dish, widget.kitchen));
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                AiBadge(),
                SizedBox(width: 8),
                Text(
                  'شرح الطبق',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (text == null)
              const Padding(
                padding: EdgeInsets.all(20),
                child: Center(
                  child: CircularProgressIndicator(color: LokmaColors.aiPurple),
                ),
              )
            else
              Text(text!, style: const TextStyle(fontSize: 15, height: 1.7)),
            const SizedBox(height: 14),
            const Text(
              'الـAI بيساعد بالشرح، بس المعلومة المعتمدة عن الحساسية هي اللي أكّدها المطبخ. إذا عندك حساسية شديدة، احكي مع المطبخ قبل الطلب.',
              style: TextStyle(
                fontSize: 12,
                color: LokmaColors.muted,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
