import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lokma/core/errors.dart';
import 'package:lokma/core/format.dart';
import 'package:lokma/data/admin.dart';
import 'package:lokma/l10n/app_localizations.dart';
import 'package:lokma/features/admin/report_sheet.dart';

class Statement extends ConsumerStatefulWidget {
  const Statement({super.key});

  @override
  ConsumerState<Statement> createState() => _StatementState();
}

class _StatementState extends ConsumerState<Statement> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  final _rate = TextEditingController(text: '0');
  Future<List<StatementRow>>? _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _rate.dispose();
    super.dispose();
  }

  void _load() {
    final pct = double.tryParse(asciiDigits(_rate.text)) ?? 0;
    final bps = (pct * 100).round().clamp(0, 3000);
    setState(
      () => _future = ref
          .read(adminRepositoryProvider)
          .statement(_month, feeBps: bps),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final months = List.generate(
      12,
      (i) => DateTime(DateTime.now().year, DateTime.now().month - i),
    );
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            DropdownButton<DateTime>(
              value: _month,
              items: months
                  .map(
                    (m) => DropdownMenuItem(
                      value: m,
                      child: Text(DateFormat.yMMMM(l.localeName).format(m)),
                    ),
                  )
                  .toList(),
              onChanged: (m) {
                if (m == null) return;
                _month = m;
                _load();
              },
            ),
            SizedBox(
              width: 140,
              child: TextField(
                controller: _rate,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.٠-٩]')),
                ],
                decoration: InputDecoration(
                  labelText: l.feeRate,
                  isDense: true,
                ),
                onSubmitted: (_) => _load(),
              ),
            ),
            IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
          ],
        ),
        const SizedBox(height: 12),
        FutureBuilder<List<StatementRow>>(
          future: _future,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            if (snap.hasError) return Text(friendlyError(snap.error!, l));
            final rows = snap.data ?? const [];
            if (rows.isEmpty) {
              return Padding(
                padding: const EdgeInsets.all(32),
                child: Center(child: Text(l.noStatement)),
              );
            }
            final totalGross = rows.fold<int>(0, (s, r) => s + r.grossAgorot);
            final totalFee = rows.fold<int>(0, (s, r) => s + r.feeAgorot);
            final totalOrders = rows.fold<int>(
              0,
              (s, r) => s + r.completedOrders,
            );
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columns: [
                  DataColumn(label: Text(l.adminKitchens)),
                  DataColumn(label: Text(l.completedOrders), numeric: true),
                  DataColumn(label: Text(l.gross), numeric: true),
                  DataColumn(label: Text(l.fee), numeric: true),
                  DataColumn(label: Text(l.declinedShort), numeric: true),
                  DataColumn(label: Text(l.noShowsShort), numeric: true),
                ],
                rows: [
                  ...rows.map(
                    (r) => DataRow(
                      cells: [
                        DataCell(Text('${r.kitchenName} · ${r.town}')),
                        DataCell(Text('${r.completedOrders}')),
                        DataCell(Text(formatShekels(r.grossAgorot))),
                        DataCell(Text(formatShekels(r.feeAgorot))),
                        DataCell(Text('${r.declined}')),
                        DataCell(Text('${r.noShows}')),
                      ],
                    ),
                  ),
                  DataRow(
                    cells: [
                      DataCell(
                        Text(
                          l.totals,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                      DataCell(
                        Text(
                          '$totalOrders',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                      DataCell(
                        Text(
                          formatShekels(totalGross),
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                      DataCell(
                        Text(
                          formatShekels(totalFee),
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                      const DataCell(Text('')),
                      const DataCell(Text('')),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}
