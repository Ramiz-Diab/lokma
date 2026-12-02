import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/errors.dart';
import '../../core/providers.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../l10n/app_localizations.dart';
import '../ai/for_you.dart';
import '../customer/menu_section.dart';
import '../customer/order_screens.dart';
import '../kitchen/kitchen_tab.dart';
import '../orders/order_alerts.dart';

/// Main app shell. Guests can browse; orders and the kitchen need sign-in.
class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final body = switch (_tab) {
      0 => const _HomeTab(),
      1 => const _SignInGate(child: MyOrdersTab()),
      2 => const _SignInGate(child: KitchenTab()),
      _ => const _AccountTab(),
    };
    return Scaffold(
      body: OrderAlerts(child: SafeArea(child: body)),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            label: l.tabHome,
          ),
          NavigationDestination(
            icon: const Icon(Icons.receipt_long_outlined),
            label: l.tabOrders,
          ),
          NavigationDestination(
            icon: const Icon(Icons.storefront_outlined),
            label: l.tabKitchen,
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline),
            label: l.tabAccount,
          ),
        ],
      ),
    );
  }
}

class _HomeTab extends ConsumerWidget {
  const _HomeTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final profile = ref.watch(myProfileProvider).value;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          profile == null ? '${l.appName} 👋' : '${profile.fullName} 👋',
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
        ),
        Text(l.tagline, style: const TextStyle(color: LokmaColors.muted)),
        const SizedBox(height: 16),
        InkWell(
          key: const Key('homeAiSearch'),
          borderRadius: BorderRadius.circular(16),
          onTap: () => context.push('/search'),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: LokmaColors.aiPurple.withValues(alpha: 0.5),
                width: 1.5,
              ),
            ),
            child: Row(
              children: [
                const Text('✨', style: TextStyle(fontSize: 18)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l.homeSearchHint,
                    style: const TextStyle(color: LokmaColors.muted),
                  ),
                ),
                const AiBadge(),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [l.exLight, l.exHearty, l.exSweet]
              .map(
                (e) => ActionChip(
                  label: Text(e, style: const TextStyle(fontSize: 12)),
                  onPressed: () => context.push(
                    Uri(path: '/search', queryParameters: {'q': e}).toString(),
                  ),
                ),
              )
              .toList(),
        ),
        const ForYouSection(),
        const SizedBox(height: 22),
        Text(
          l.todayMenu,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        const MenuSection(),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.startKitchenTitle,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(l.startKitchenBody),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () => context.push(
                    ref.read(sessionProvider) == null
                        ? '/login'
                        : '/kitchen/setup',
                  ),
                  child: Text(l.startKitchenCta),
                ),
              ],
            ),
          ),
        ),
      ],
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
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.lock_outline, size: 48, color: LokmaColors.muted),
            const SizedBox(height: 12),
            Text(l.loginRequired, style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => context.push('/login'),
              child: Text(l.signIn),
            ),
          ],
        ),
      ),
    );
  }
}

class _AccountTab extends ConsumerWidget {
  const _AccountTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final session = ref.watch(sessionProvider);
    final profile = ref.watch(myProfileProvider).value;
    final locale = ref.watch(localeProvider).languageCode;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          l.tabAccount,
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 12),
        if (profile != null)
          Card(
            child: ListTile(
              leading: const CircleAvatar(child: Icon(Icons.person)),
              title: Text(profile.fullName),
              subtitle: Text(profile.town ?? ''),
            ),
          ),
        const SizedBox(height: 12),
        Text(l.language, style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        SegmentedButton<String>(
          segments: const [
            ButtonSegment(value: 'ar', label: Text('العربية')),
            ButtonSegment(value: 'he', label: Text('עברית')),
            ButtonSegment(value: 'en', label: Text('English')),
          ],
          selected: {locale},
          onSelectionChanged: (v) =>
              ref.read(localeProvider.notifier).set(v.first),
        ),
        const SizedBox(height: 24),
        if (profile?.isAdmin == true) ...[
          FilledButton.icon(
            icon: const Icon(Icons.admin_panel_settings_outlined),
            label: Text(l.adminPanel),
            onPressed: () => context.push('/admin'),
          ),
          const SizedBox(height: 12),
        ],
        if (session == null)
          FilledButton(
            onPressed: () => context.push('/login'),
            child: Text(l.signIn),
          )
        else ...[
          OutlinedButton.icon(
            icon: const Icon(Icons.logout),
            label: Text(l.signOut),
            onPressed: () => ref.read(supabaseProvider).auth.signOut(),
          ),
          const SizedBox(height: 32),
          TextButton.icon(
            key: const Key('deleteAccount'),
            style: TextButton.styleFrom(
              foregroundColor: LokmaColors.terracotta,
            ),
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
            style: FilledButton.styleFrom(
              backgroundColor: LokmaColors.terracotta,
            ),
            onPressed: () => Navigator.pop(c, true),
            child: Text(l.deleteAccountConfirm),
          ),
        ],
      ),
    );
    if (yes != true) return;
    final db = ref.read(supabaseProvider);
    try {
      final res = await db.functions.invoke('delete-account');
      if (res.data is Map && (res.data as Map)['ok'] == true) {
        await db.auth.signOut();
        if (context.mounted) showSnack(context, l.accountDeleted);
      }
    } on FunctionException catch (e) {
      final code = e.details is Map ? (e.details as Map)['error'] : null;
      if (context.mounted) {
        showSnack(
          context,
          code == 'LOKMA_OPEN_ORDERS' ? l.errOpenOrders : l.errGeneric,
        );
      }
    } catch (e) {
      if (context.mounted) showSnack(context, friendlyError(e, l));
    }
  }
}
