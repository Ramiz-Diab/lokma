import 'package:flutter/material.dart';

import '../app_state.dart';
import '../mock_ai.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';
import 'add_dish_screen.dart';
import 'chat_screen.dart';

class CookShell extends StatefulWidget {
  const CookShell({super.key});

  @override
  State<CookShell> createState() => _CookShellState();
}

class _CookShellState extends State<CookShell> {
  int tab = 0;

  @override
  Widget build(BuildContext context) {
    final k = AppState.instance.myKitchen;
    return Scaffold(
      appBar: AppBar(
        title: Text('${k.emoji} ${k.name}'),
        leading: IconButton(
          tooltip: 'رجوع',
          icon: const Icon(Icons.logout),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: switch (tab) {
        0 => const _CookOrders(),
        1 => const _CookDishes(),
        _ => const _CookInsights(),
      },
      floatingActionButton: tab == 1
          ? FloatingActionButton.extended(
              backgroundColor: LokmaColors.aiPurple,
              foregroundColor: Colors.white,
              icon: const Text('✨', style: TextStyle(fontSize: 18)),
              label: const Text('طبق جديد'),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AddDishScreen()),
              ),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            label: 'الطلبات',
          ),
          NavigationDestination(
            icon: Icon(Icons.restaurant_menu),
            label: 'أطباقي',
          ),
          NavigationDestination(
            icon: Icon(Icons.auto_graph),
            label: 'توقّعات AI',
          ),
        ],
      ),
    );
  }
}

class _CookOrders extends StatelessWidget {
  const _CookOrders();

  @override
  Widget build(BuildContext context) {
    final s = AppState.instance;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        final active = s.cookOrders.where(
          (o) => o.status != OrderStatus.rejected,
        );
        final income = active.fold<int>(0, (sum, o) => sum + o.total);
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                _Stat(label: 'طلبات', value: '${active.length}'),
                const SizedBox(width: 10),
                _Stat(label: 'دخل متوقّع', value: '$income ₪'),
                const SizedBox(width: 10),
                _Stat(label: 'تقييمك', value: '⭐ ${s.myKitchen.rating}'),
              ],
            ),
            const SizedBox(height: 14),
            if (s.cookOrders.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text('ما في طلبات لهلّق', textAlign: TextAlign.center),
              ),
            ...s.cookOrders.map((o) => _CookOrderCard(order: o)),
            const SizedBox(height: 12),
            const Text(
              'نصيحة للعرض: اطلب من شاشة الزبون طبق من "مطبخ أم سليم"، ورح يوصل هون.',
              style: TextStyle(fontSize: 12, color: LokmaColors.muted),
              textAlign: TextAlign.center,
            ),
          ],
        );
      },
    );
  }
}

class _Stat extends StatelessWidget {
  final String label, value;
  const _Stat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFF0E4D7)),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            Text(
              label,
              style: const TextStyle(fontSize: 12, color: LokmaColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}

class _CookOrderCard extends StatelessWidget {
  final Order order;
  const _CookOrderCard({required this.order});

  @override
  Widget build(BuildContext context) {
    final s = AppState.instance;
    final o = order;
    Widget actions;
    switch (o.status) {
      case OrderStatus.sent:
        actions = Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => s.reject(o),
                child: const Text('اعتذار'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: FilledButton(
                onPressed: () => s.advance(o),
                child: const Text('قبول الطلب'),
              ),
            ),
          ],
        );
      case OrderStatus.accepted:
        actions = SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: () => s.advance(o),
            child: const Text('الطلب جاهز ✓'),
          ),
        );
      case OrderStatus.ready:
        actions = SizedBox(
          width: double.infinity,
          child: FilledButton(
            style: FilledButton.styleFrom(backgroundColor: LokmaColors.olive),
            onPressed: () => s.advance(o),
            child: const Text('الزبون استلم'),
          ),
        );
      case OrderStatus.pickedUp:
        actions = Text(
          o.rating == null
              ? '✓ تم التسليم'
              : '✓ تم التسليم · تقييم ${o.rating}⭐',
          style: const TextStyle(
            color: LokmaColors.olive,
            fontWeight: FontWeight.w700,
          ),
        );
      case OrderStatus.rejected:
        actions = const Text(
          'اعتذرتي عن الطلب',
          style: TextStyle(color: LokmaColors.muted),
        );
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(o.dish.emoji, style: const TextStyle(fontSize: 32)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${o.dish.name} × ${o.qty}',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      Text(
                        '${o.customerName} · ${o.dayLabel} · ${o.delivery ? "توصيل" : "استلام"}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: LokmaColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '${o.total} ₪',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                IconButton(
                  tooltip: 'شات',
                  icon: const Icon(Icons.chat_bubble_outline),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ChatScreen(
                        kitchen: s.myKitchen,
                        mine: false,
                        otherName: o.customerName,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            actions,
          ],
        ),
      ),
    );
  }
}

class _CookDishes extends StatelessWidget {
  const _CookDishes();

  @override
  Widget build(BuildContext context) {
    final s = AppState.instance;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) => ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
        children: [
          const Text(
            'منيو اليوم',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          const Text(
            'حدّدي كم صحن متوفّر. لما يخلصوا، الطبق بيوقف لحاله.',
            style: TextStyle(color: LokmaColors.muted),
          ),
          const SizedBox(height: 8),
          ...s.myDishes.map(
            (d) => Card(
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Row(
                  children: [
                    DishThumb(dish: d, size: 56),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            d.name,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            '${d.price} ₪ · حجوزات بكرة متاحة: ${d.tomorrowLeft}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: LokmaColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => s.setPortions(d, d.portionsLeft - 1),
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                    Text(
                      '${d.portionsLeft}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    IconButton(
                      onPressed: () => s.setPortions(d, d.portionsLeft + 1),
                      icon: const Icon(Icons.add_circle_outline),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CookInsights extends StatelessWidget {
  const _CookInsights();

  @override
  Widget build(BuildContext context) {
    final s = AppState.instance;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        final mine = s.myDishes;
        final forecast = MockAi.forecast(mine);
        final maxSold = mine.fold<int>(
          1,
          (m, d) => d.soldThisWeek > m ? d.soldThisWeek : m,
        );
        final sorted = [...mine]
          ..sort((a, b) => b.soldThisWeek.compareTo(a.soldThisWeek));
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            AiPanel(
              title: 'شو تحضّري يوم ${tomorrowName()}؟',
              child: Column(
                children: forecast
                    .map(
                      (f) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          children: [
                            Text(
                              f.dish.emoji,
                              style: const TextStyle(fontSize: 26),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${f.dish.name}: حضّري ${f.portions} صحون',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    f.reason,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: LokmaColors.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
            AiPanel(
              title: 'الأكثر طلباً هالأسبوع',
              child: Column(
                children: sorted
                    .map(
                      (d) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 130,
                              child: Text(
                                d.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: LinearProgressIndicator(
                                  value: d.soldThisWeek / maxSold,
                                  minHeight: 10,
                                  color: LokmaColors.aiPurple,
                                  backgroundColor: Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text('${d.soldThisWeek}'),
                          ],
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
            const AiPanel(
              title: 'أكل ضايع',
              child: Text(
                'هالأسبوع ضاع صحنين بس، والأسبوع الماضي ضاعوا 6. التوقّعات عم تزبط معك 👏',
                style: TextStyle(height: 1.6),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'التوقّعات بتصير أدق كل ما يزيد عدد الطلبات. بأول أسابيع بتكون تقريبية.',
              style: TextStyle(fontSize: 12, color: LokmaColors.muted),
              textAlign: TextAlign.center,
            ),
          ],
        );
      },
    );
  }
}
