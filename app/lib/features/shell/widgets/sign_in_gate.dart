import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lokma/core/providers.dart';
import 'package:lokma/core/widgets.dart';
import 'package:lokma/l10n/app_localizations.dart';

class SignInGate extends ConsumerWidget {
  final Widget child;
  const SignInGate({super.key, required this.child});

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
