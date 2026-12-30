import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:lokma/core/errors.dart';
import 'package:lokma/core/providers.dart';
import 'package:lokma/core/widgets.dart';
import 'package:lokma/data/admin.dart';
import 'package:lokma/l10n/app_localizations.dart';

final adminRepositoryProvider = Provider<AdminRepository>(
  (ref) => AdminRepository(ref.watch(backendProvider)),
);

extension ReportReasonLabel on ReportReason {
  String label(AppLocalizations l) => switch (this) {
    ReportReason.foodQuality => l.reason_food_quality,
    ReportReason.allergy => l.reason_allergy,
    ReportReason.noShow => l.reason_no_show,
    ReportReason.late => l.reason_late,
    ReportReason.behaviour => l.reason_behaviour,
    ReportReason.hygiene => l.reason_hygiene,
    ReportReason.other => l.reason_other,
  };
}

/// Bottom sheet for reporting a problem with an order (customer or cook).
class ReportSheet extends ConsumerStatefulWidget {
  final String orderId;
  const ReportSheet({super.key, required this.orderId});

  static Future<void> show(BuildContext context, String orderId) =>
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        builder: (_) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: ReportSheet(orderId: orderId),
        ),
      );

  @override
  ConsumerState<ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends ConsumerState<ReportSheet> {
  ReportReason? _reason;
  final _body = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _body.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final l = AppLocalizations.of(context);
    if (_reason == null) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(adminRepositoryProvider)
          .report(widget.orderId, _reason!, _body.text);
      if (!mounted) return;
      Navigator.pop(context);
      showSnack(context, l.reportSent);
    } catch (e) {
      if (mounted) showSnack(context, friendlyError(e, l));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l.reportTitle,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: ReportReason.values
                  .map(
                    (r) => ChoiceChip(
                      label: ChipText(r.label(l)),
                      selected: _reason == r,
                      onSelected: (_) => setState(() => _reason = r),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _body,
              maxLength: 1000,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: l.reportDetails,
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            BusyButton(
              label: l.reportSend,
              busy: _busy,
              onPressed: _reason == null ? null : _send,
            ),
          ],
        ),
      ),
    );
  }
}
