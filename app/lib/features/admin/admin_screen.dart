import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lokma/core/providers.dart';
import 'package:lokma/l10n/app_localizations.dart';
import 'package:lokma/features/admin/overview_section.dart';
import 'package:lokma/features/admin/kitchens_section.dart';
import 'package:lokma/features/admin/reports_section.dart';
import 'package:lokma/features/admin/statement_editor.dart';

/// Admin web panel: overview, kitchen approval, reports, monthly statements.
/// Access is enforced by the database (is_admin); this screen only hides the UI.
class AdminScreen extends ConsumerWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final profile = ref.watch(myProfileProvider);
    if (profile.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (profile.value?.isAdmin != true) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(l.adminOnly)),
      );
    }
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l.adminPanel),
          bottom: TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: l.adminOverview),
              Tab(text: l.adminKitchens),
              Tab(text: l.adminReports),
              Tab(text: l.adminStatements),
            ],
          ),
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1000),
            child: const TabBarView(
              children: [Overview(), Kitchens(), Reports(), Statement()],
            ),
          ),
        ),
      ),
    );
  }
}
