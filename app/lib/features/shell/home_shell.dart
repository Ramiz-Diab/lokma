import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/avoid.dart';
import '../../core/errors.dart';
import '../../core/format.dart';
import '../../core/providers.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/labels.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../ai/ai_search_screen.dart';
import '../ai/for_you.dart';
import '../customer/cart_provider.dart';
import '../customer/customer_providers.dart';
import '../customer/kitchens_section.dart';
import '../customer/menu_section.dart';
import '../customer/order_screens.dart';
import '../kitchen/kitchen_providers.dart';
import '../kitchen/kitchen_tab.dart';
import '../orders/order_alerts.dart';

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
      _Tab.home => _HomeTab(
        onAsk: _ask,
        onProfile: () => setState(() => _tab = _Tab.profile),
      ),
      _Tab.ask => AiSearchScreen(
        key: ValueKey(_askRun),
        initialQuery: _askQuery,
        embedded: true,
      ),
      _Tab.orders => const _SignInGate(child: MyOrdersTab()),
      _Tab.kitchen => const _SignInGate(child: KitchenTab()),
      _Tab.profile => const _ProfileTab(),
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

class _HomeTab extends ConsumerWidget {
  final void Function([String q]) onAsk;
  final VoidCallback onProfile;
  const _HomeTab({required this.onAsk, required this.onProfile});

  static const _cats = [
    DishTag.light,
    DishTag.hearty,
    DishTag.traditional,
    DishTag.vegetarian,
    DishTag.sweet,
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final avoid = ref.watch(avoidProvider);
    final tag = ref.watch(homeTagProvider);
    final cheap = ref.watch(homeCheapProvider);
    final signedIn = ref.watch(sessionProvider) != null;
    final hasKitchen = ref.watch(myKitchenProvider).value != null;
    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(menuProvider);
        await ref.read(menuProvider.future);
      },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        children: [
          Row(
            children: [
              LokmaLogo(name: l.appName),
              const Spacer(),
              const CartButton(),
            ],
          ),
          const SizedBox(height: 4),
          const Align(
            alignment: AlignmentDirectional.centerStart,
            child: TownButton(),
          ),
          const SizedBox(height: 10),
          ScreenTitle(l.homeAskTitle),
          const SizedBox(height: 12),
          Material(
            color: LokmaColors.field,
            shape: const StadiumBorder(
              side: BorderSide(color: LokmaColors.line),
            ),
            child: InkWell(
              key: const Key('homeAiSearch'),
              customBorder: const StadiumBorder(),
              onTap: () => onAsk(),
              child: SizedBox(
                height: 52,
                child: Row(
                  children: [
                    const SizedBox(width: 16),
                    const Icon(Icons.search, color: LokmaColors.muted),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        l.homeSearchHint,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: LokmaColors.muted,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsetsDirectional.only(end: 12),
                      child: AiBadge(),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Material(
              color: LokmaColors.aiTintSoft,
              shape: const StadiumBorder(),
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: signedIn ? onProfile : () => context.push('/login'),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.shield_outlined,
                        size: 16,
                        color: LokmaColors.aiInk,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          avoid.isEmpty
                              ? l.avoidChipNone
                              : l.avoidChip(joinAllergens(avoid, l)),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: LokmaColors.aiInk,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        l.edit,
                        style: const TextStyle(
                          color: LokmaColors.aiInk,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          decoration: TextDecoration.underline,
                          decorationColor: LokmaColors.aiInk,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final t in <DishTag?>[null, ..._cats])
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      label: ChipText(t == null ? l.allFilter : t.label(l)),
                      selected: tag == t,
                      onSelected: (_) =>
                          ref.read(homeTagProvider.notifier).set(t),
                    ),
                  ),
                FilterChip(
                  key: const Key('cheapChip'),
                  label: ChipText(l.upToPrice(formatShekels(cheapLimitAgorot))),
                  selected: cheap,
                  onSelected: (_) =>
                      ref.read(homeCheapProvider.notifier).toggle(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const AiPicksSection(),
          const SizedBox(height: 24),
          const DayChips(),
          const SizedBox(height: 16),
          const NearbyKitchensSection(),
          const SizedBox(height: 16),
          SectionTitle(l.cooksMenuToday),
          const SizedBox(height: 10),
          const MenuSection(),
          if (!hasKitchen) ...[
            const SizedBox(height: 16),
            _StartKitchenCard(signedIn: signedIn),
          ],
        ],
      ),
    );
  }
}

class _StartKitchenCard extends StatelessWidget {
  final bool signedIn;
  const _StartKitchenCard({required this.signedIn});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: LokmaColors.aiTint,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l.startKitchenTitle,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            l.startKitchenBody,
            style: const TextStyle(color: Color(0xFF431407), height: 1.45),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () =>
                context.push(signedIn ? '/kitchen/setup' : '/login'),
            child: Text(l.startKitchenCta),
          ),
        ],
      ),
    );
  }
}

class _SignInGate extends ConsumerWidget {
  final Widget child;
  const _SignInGate({required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    if (ref.watch(sessionProvider) != null) return child;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: EmptyPanel(
          text: l.loginRequired,
          cta: l.signIn,
          onCta: () => context.push('/login'),
        ),
      ),
    );
  }
}

class _ProfileTab extends ConsumerWidget {
  const _ProfileTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final session = ref.watch(sessionProvider);
    final profile = ref.watch(myProfileProvider).value;
    final locale = ref.watch(localeProvider).languageCode;
    final hasKitchen = ref.watch(myKitchenProvider).value != null;
    final name = profile?.fullName.trim() ?? '';
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
      children: [
        ScreenTitle(l.tabAccount),
        const SizedBox(height: 18),
        if (profile != null) ...[
          Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: LokmaColors.aiTint,
                child: Text(
                  name.isEmpty ? '?' : name.characters.first,
                  style: const TextStyle(
                    color: LokmaColors.aiInk,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if ((profile.town ?? '').isNotEmpty)
                      Text(
                        profile.town!,
                        style: const TextStyle(color: LokmaColors.muted),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
        ],
        const _AvoidCard(),
        const SizedBox(height: 18),
        Text(l.language, style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        SegmentedButton<String>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: 'ar', label: Text('العربية')),
            ButtonSegment(value: 'he', label: Text('עברית')),
            ButtonSegment(value: 'en', label: Text('English')),
          ],
          selected: {locale},
          onSelectionChanged: (v) =>
              ref.read(localeProvider.notifier).set(v.first),
        ),
        const SizedBox(height: 18),
        if (session != null && !hasKitchen) ...[
          _RowLink(
            label: l.startKitchenCta,
            icon: Icons.storefront_outlined,
            onTap: () => context.push('/kitchen/setup'),
          ),
          const SizedBox(height: 10),
        ],
        if (profile?.isAdmin == true) ...[
          _RowLink(
            label: l.adminPanel,
            icon: Icons.admin_panel_settings_outlined,
            onTap: () => context.push('/admin'),
          ),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 8),
        if (session == null)
          FilledButton(
            onPressed: () => context.push('/login'),
            child: Text(l.signIn),
          )
        else ...[
          OutlinedButton.icon(
            icon: const Icon(Icons.logout),
            label: Text(l.signOut),
            onPressed: () => ref.read(backendProvider).auth.signOut(),
          ),
          const SizedBox(height: 24),
          TextButton.icon(
            key: const Key('deleteAccount'),
            style: TextButton.styleFrom(foregroundColor: LokmaColors.warn),
            icon: const Icon(Icons.delete_forever_outlined),
            label: Text(l.deleteAccount),
            onPressed: () => _deleteAccount(context, ref),
          ),
        ],
      ],
    );
  }

  Future<void> _deleteAccount(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.deleteAccountTitle),
        content: Text(l.deleteAccountBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(l.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: LokmaColors.warnInk),
            onPressed: () => Navigator.pop(c, true),
            child: Text(l.deleteAccountConfirm),
          ),
        ],
      ),
    );
    if (yes != true) return;
    final backend = ref.read(backendProvider);
    try {
      final res = await backend.call('deleteAccount');
      if (res is Map && res['ok'] == true) {
        await backend.auth.signOut();
        if (context.mounted) showSnack(context, l.accountDeleted);
      }
    } catch (e) {
      if (context.mounted) showSnack(context, friendlyError(e, l));
    }
  }
}

/// "What AI avoids for you": chips the customer taps, saved to the profile.
/// The common allergens show first; the rare ones open with "more".
/// Nuts and peanuts are one chip: the app already treats them as one.
class _AvoidCard extends ConsumerStatefulWidget {
  const _AvoidCard();

  @override
  ConsumerState<_AvoidCard> createState() => _AvoidCardState();
}

/// One chip: a label and the allergens it stands for.
typedef _AvoidChoice = ({String Function(AppLocalizations) label, Set<Allergen> allergens});

final List<_AvoidChoice> _commonChoices = [
  (label: (l) => l.allergen_gluten, allergens: {Allergen.gluten}),
  (label: (l) => l.allergen_dairy, allergens: {Allergen.dairy}),
  (label: (l) => l.allergen_eggs, allergens: {Allergen.eggs}),
  (label: (l) => l.avoidNuts, allergens: {Allergen.treeNuts, Allergen.peanuts}),
  (label: (l) => l.allergen_sesame, allergens: {Allergen.sesame}),
  (label: (l) => l.allergen_fish, allergens: {Allergen.fish}),
];

final List<_AvoidChoice> _rareChoices = [
  (label: (l) => l.allergen_shellfish, allergens: {Allergen.shellfish}),
  (label: (l) => l.allergen_soy, allergens: {Allergen.soy}),
  (label: (l) => l.allergen_celery, allergens: {Allergen.celery}),
  (label: (l) => l.allergen_mustard, allergens: {Allergen.mustard}),
  (label: (l) => l.allergen_sulphites, allergens: {Allergen.sulphites}),
];

class _AvoidCardState extends ConsumerState<_AvoidCard> {
  Set<Allergen>? _pending;
  bool _showRare = false;

  Future<void> _toggle(Set<Allergen> group, bool on) async {
    final l = AppLocalizations.of(context);
    final next = Set<Allergen>.of(_pending ?? ref.read(avoidProvider));
    on ? next.addAll(group) : next.removeAll(group);
    setState(() => _pending = next);
    try {
      await saveAvoid(ref, next);
    } catch (e) {
      if (mounted) {
        setState(() => _pending = null);
        showSnack(context, friendlyError(e, l));
      }
    }
  }

  Widget _chip(AppLocalizations l, _AvoidChoice c, Set<Allergen> avoid) {
    final on = c.allergens.any(avoid.contains);
    return FilterChip(
      key: Key('avoid_${c.allergens.first.db}'),
      label: Text(c.label(l)),
      selected: on,
      onSelected: (v) => _toggle(c.allergens, v),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final signedIn = ref.watch(sessionProvider) != null;
    final saved = ref.watch(avoidProvider);
    if (_pending != null &&
        _pending!.length == saved.length &&
        _pending!.containsAll(saved)) {
      _pending = null;
    }
    final avoid = _pending ?? saved;
    // A rare allergen already chosen keeps the rare chips open, so it is never hidden.
    final rareChosen = _rareChoices.any((c) => c.allergens.any(avoid.contains));
    final showRare = _showRare || rareChosen;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      decoration: BoxDecoration(
        color: LokmaColors.panel,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionTitle(l.avoidTitle, ai: true),
          const SizedBox(height: 4),
          Text(
            signedIn ? l.avoidBody : l.avoidGuest,
            style: const TextStyle(
              fontSize: 13,
              color: LokmaColors.muted,
              height: 1.4,
            ),
          ),
          if (signedIn) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in _commonChoices) _chip(l, c, avoid),
                if (showRare)
                  for (final c in _rareChoices) _chip(l, c, avoid),
              ],
            ),
            if (!rareChosen)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  key: const Key('avoid_more'),
                  onPressed: () => setState(() => _showRare = !_showRare),
                  icon: Icon(showRare ? Icons.expand_less : Icons.expand_more),
                  label: Text(showRare ? l.avoidLess : l.avoidMore),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _RowLink extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  const _RowLink({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: const BorderSide(color: LokmaColors.line),
    ),
    child: InkWell(
      customBorder: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      onTap: onTap,
      child: SizedBox(
        height: 56,
        child: Row(
          children: [
            const SizedBox(width: 16),
            Icon(icon, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const Icon(Icons.chevron_right, textDirection: TextDirection.ltr),
            const SizedBox(width: 12),
          ],
        ),
      ),
    ),
  );
}
