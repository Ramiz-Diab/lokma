import 'package:flutter/material.dart';

import '../app_state.dart';
import '../mock_ai.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';
import 'ai_search_screen.dart';
import 'dish_detail_screen.dart';
import 'order_status_screen.dart';

class CustomerShell extends StatefulWidget {
  const CustomerShell({super.key});

  @override
  State<CustomerShell> createState() => _CustomerShellState();
}

class _CustomerShellState extends State<CustomerShell> {
  int tab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: tab == 0 ? const _CustomerHome() : const _CustomerOrders(),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            label: 'الرئيسية',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            label: 'طلباتي',
          ),
        ],
      ),
    );
  }
}

void openDish(BuildContext context, Dish d) => Navigator.push(
  context,
  MaterialPageRoute(builder: (_) => DishDetailScreen(dish: d)),
);

void openSearch(BuildContext context, String q) => Navigator.push(
  context,
  MaterialPageRoute(builder: (_) => AiSearchScreen(initialQuery: q)),
);

class _CustomerHome extends StatelessWidget {
  const _CustomerHome();

  static const examples = [
    'خفيف وصحي بأقل من 40 شيكل',
    'إشي بلدي مشبع',
    'حلو للضيوف',
    'نباتي بدون غلوتين',
  ];

  @override
  Widget build(BuildContext context) {
    final s = AppState.instance;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        final recs = MockAi.recommend(
          s.dishes,
          s.customerTaste,
          s.customerOrders.map((o) => o.dish.kitchenId).toSet(),
          (d) => s.kitchenOf(d).rating,
        );
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'أهلاً 👋',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Row(
                        children: [
                          Icon(
                            Icons.location_on,
                            size: 16,
                            color: LokmaColors.terracotta,
                          ),
                          SizedBox(width: 2),
                          Text(
                            'الناصرة والمنطقة',
                            style: TextStyle(color: LokmaColors.muted),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'رجوع',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.logout),
                ),
              ],
            ),
            const SizedBox(height: 16),
            InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => openSearch(context, ''),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 16,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: LokmaColors.aiPurple.withValues(alpha: 0.5),
                    width: 1.5,
                  ),
                ),
                child: const Row(
                  children: [
                    Text('✨', style: TextStyle(fontSize: 18)),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'شو نفسك تاكل اليوم؟ اكتب بكلماتك...',
                        style: TextStyle(
                          color: LokmaColors.muted,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    AiBadge(),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: examples
                  .map(
                    (e) => ActionChip(
                      label: Text(e, style: const TextStyle(fontSize: 12)),
                      onPressed: () => openSearch(context, e),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 22),
            const Row(
              children: [
                Text(
                  'مقترح إلك',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                SizedBox(width: 8),
                AiBadge(),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 200,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: recs.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (context, i) => _RecCard(result: recs[i]),
              ),
            ),
            const SizedBox(height: 22),
            const Text(
              'منيو اليوم من حواليك',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            ...s.dishes.map(
              (d) => DishCard(dish: d, onTap: () => openDish(context, d)),
            ),
          ],
        );
      },
    );
  }
}

class _RecCard extends StatelessWidget {
  final AiResult result;
  const _RecCard({required this.result});

  @override
  Widget build(BuildContext context) {
    final d = result.dish;
    return SizedBox(
      width: 160,
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => openDish(context, d),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 84,
                width: double.infinity,
                color: d.color,
                alignment: Alignment.center,
                child: Text(d.emoji, style: const TextStyle(fontSize: 42)),
              ),
              Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      d.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      '${d.price} ₪',
                      style: const TextStyle(
                        color: LokmaColors.terracotta,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      result.reasons.first,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: LokmaColors.aiPurple,
                      ),
                    ),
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

class _CustomerOrders extends StatelessWidget {
  const _CustomerOrders();

  @override
  Widget build(BuildContext context) {
    final s = AppState.instance;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        if (s.customerOrders.isEmpty) {
          return const Center(
            child: Text(
              'لسا ما طلبت إشي 🍽️',
              style: TextStyle(fontSize: 16, color: LokmaColors.muted),
            ),
          );
        }
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'طلباتي',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            ...s.customerOrders.map(
              (o) => Card(
                child: ListTile(
                  leading: Text(
                    o.dish.emoji,
                    style: const TextStyle(fontSize: 30),
                  ),
                  title: Text('${o.dish.name} × ${o.qty}'),
                  subtitle: Text('${statusLabels[o.status]} · ${o.dayLabel}'),
                  trailing: Text(
                    '${o.total} ₪',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => OrderStatusScreen(order: o),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
