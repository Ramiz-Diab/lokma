import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lokma/core/errors.dart';
import 'package:lokma/core/theme.dart';
import 'package:lokma/core/widgets.dart';
import 'package:lokma/data/admin.dart';
import 'package:lokma/l10n/app_localizations.dart';
import 'package:lokma/features/admin/report_sheet.dart';
import 'package:lokma/features/admin/admin_providers.dart';
import 'package:lokma/features/admin/widgets/admin_async.dart';

class Reports extends ConsumerWidget {
  const Reports({super.key});

  Future<void> _resolve(
    BuildContext context,
    WidgetRef ref,
    ProblemReport r,
  ) async {
    final l = AppLocalizations.of(context);
    final c = TextEditingController();
    final note = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.resolve),
        content: TextField(
          controller: c,
          maxLines: 3,
          decoration: InputDecoration(hintText: l.resolveNote),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, c.text),
            child: Text(l.resolve),
          ),
        ],
      ),
    );
    c.dispose();
    if (note == null) return;
    try {
      await ref.read(adminRepositoryProvider).resolve(r.id, note);
      ref.invalidate(reportsProvider);
      ref.invalidate(overviewProvider);
    } catch (e) {
      if (context.mounted) showSnack(context, friendlyError(e, l));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final showResolved = ref.watch(showResolvedProvider);
    return RefreshIndicator(
      onRefresh: () => ref.refresh(reportsProvider.future),
      child: adminAsync(ref.watch(reportsProvider), l, (list) {
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: showResolved,
              onChanged: (_) =>
                  ref.read(showResolvedProvider.notifier).toggle(),
              title: Text(l.showResolved),
            ),
            if (list.isEmpty)
              Padding(
                padding: const EdgeInsets.all(32),
                child: Center(child: Text(l.noReports)),
              ),
            ...list.map(
              (r) => Card(
                child: ListTile(
                  isThreeLine: true,
                  leading: Icon(
                    r.reason == ReportReason.allergy
                        ? Icons.warning_amber_rounded
                        : Icons.flag_outlined,
                    color: r.reason == ReportReason.allergy
                        ? LokmaColors.terracotta
                        : LokmaColors.muted,
                  ),
                  title: Text('${r.reason.label(l)} · ${r.kitchenName ?? ''}'),
                  subtitle: Text(
                    [
                      if (r.orderNumber != null) l.orderRef(r.orderNumber!),
                      DateFormat.yMMMd(l.localeName)
                          .add_Hm()
                          .format(r.createdAt.toLocal()),
                      if (r.body.isNotEmpty) r.body,
                      if (r.resolved && r.adminNote.isNotEmpty)
                        '✓ ${r.adminNote}',
                    ].join('\n'),
                  ),
                  trailing: r.resolved
                      ? Text(
                          l.resolved,
                          style: const TextStyle(color: LokmaColors.olive),
                        )
                      : TextButton(
                          onPressed: () => _resolve(context, ref, r),
                          child: Text(l.resolve),
                        ),
                ),
              ),
            ),
          ],
        );
      }),
    );
  }
}
