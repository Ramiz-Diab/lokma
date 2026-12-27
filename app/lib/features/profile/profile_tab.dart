import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lokma/core/errors.dart';
import 'package:lokma/core/providers.dart';
import 'package:lokma/core/theme.dart';
import 'package:lokma/core/widgets.dart';
import 'package:lokma/l10n/app_localizations.dart';
import 'package:lokma/features/kitchen/kitchen_providers.dart';
import 'package:lokma/features/profile/widgets/avoid_card.dart';
import 'package:lokma/features/profile/widgets/row_link.dart';

class ProfileTab extends ConsumerWidget {
  const ProfileTab({super.key});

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
        const AvoidCard(),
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
          RowLink(
            label: l.startKitchenCta,
            icon: Icons.storefront_outlined,
            onTap: () => context.push('/kitchen/setup'),
          ),
          const SizedBox(height: 10),
        ],
        if (profile?.isAdmin == true) ...[
          RowLink(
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
