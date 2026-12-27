import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lokma/core/widgets.dart';
import 'package:lokma/l10n/app_localizations.dart';
import 'package:lokma/features/f1_ai_search/ai_search_screen.dart';
import 'package:lokma/features/f2_cart_checkout/cart_provider.dart';
import 'package:lokma/features/f2_cart_checkout/my_orders_tab.dart';
import 'package:lokma/features/kitchen/kitchen_providers.dart';
import 'package:lokma/features/kitchen/kitchen_tab.dart';
import 'package:lokma/features/orders/order_alerts.dart';
import 'package:lokma/features/shell/home_tab.dart';
import 'package:lokma/features/shell/widgets/sign_in_gate.dart';
import 'package:lokma/features/profile/profile_tab.dart';

enum _Tab { home, ask, orders, kitchen, profile }

/// Main app shell. Guests can browse and ask the AI; orders need sign-in.
/// The kitchen tab appears once the user has opened a kitchen.
class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  _Tab _tab = _Tab.home;
  String _askQuery = '';
  int _askRun = 0;

  void _ask([String q = '']) => setState(() {
    _askQuery = q;
    _askRun++;
    _tab = _Tab.ask;
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final hasKitchen = ref.watch(myKitchenProvider).value != null;
    final tabs = [
      _Tab.home,
      _Tab.ask,
      _Tab.orders,
      if (hasKitchen) _Tab.kitchen,
      _Tab.profile,
    ];
    final tab = tabs.contains(_tab) ? _tab : _Tab.home;
    final body = switch (tab) {
      _Tab.home => HomeTab(
        onAsk: _ask,
        onProfile: () => setState(() => _tab = _Tab.profile),
      ),
      _Tab.ask => AiSearchScreen(
        key: ValueKey(_askRun),
        initialQuery: _askQuery,
        embedded: true,
      ),
      _Tab.orders => const SignInGate(child: MyOrdersTab()),
      _Tab.kitchen => const SignInGate(child: KitchenTab()),
      _Tab.profile => const ProfileTab(),
    };
    NavigationDestination dest(
      IconData icon,
      IconData selected,
      String label,
    ) => NavigationDestination(
      icon: Icon(icon),
      selectedIcon: Icon(selected),
      label: label,
    );
    return Scaffold(
      body: OrderAlerts(
        child: SafeArea(
          child: Column(
            children: [
              Expanded(child: body),
              if (tab == _Tab.home || tab == _Tab.ask) const CartBar(),
            ],
          ),
        ),
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: Color(0xFFEDEDED))),
        ),
        child: NavigationBar(
          selectedIndex: tabs.indexOf(tab),
          onDestinationSelected: (i) => setState(() => _tab = tabs[i]),
          destinations: [
            for (final t in tabs)
              switch (t) {
                _Tab.home => dest(Icons.home_outlined, Icons.home, l.tabHome),
                _Tab.ask => dest(aiIcon, aiIcon, l.tabAsk),
                _Tab.orders => dest(
                  Icons.receipt_long_outlined,
                  Icons.receipt_long,
                  l.tabOrders,
                ),
                _Tab.kitchen => dest(
                  Icons.storefront_outlined,
                  Icons.storefront,
                  l.tabKitchen,
                ),
                _Tab.profile => dest(
                  Icons.person_outline,
                  Icons.person,
                  l.tabAccount,
                ),
              },
          ],
        ),
      ),
    );
  }
}
