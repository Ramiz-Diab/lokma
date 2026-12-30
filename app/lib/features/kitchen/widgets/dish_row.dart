import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lokma/core/errors.dart';
import 'package:lokma/core/format.dart';
import 'package:lokma/core/theme.dart';
import 'package:lokma/core/widgets.dart';
import 'package:lokma/data/models.dart';
import 'package:lokma/l10n/app_localizations.dart';
import 'package:lokma/features/kitchen/kitchen_providers.dart';

class DishRow extends ConsumerStatefulWidget {
  final Dish dish;
  final DateTime day;
  const DishRow({super.key, required this.dish, required this.day});

  @override
  ConsumerState<DishRow> createState() => _DishRowState();
}

class _DishRowState extends ConsumerState<DishRow> {
  bool _busy = false;

  Future<void> _set(int total) async {
    final l = AppLocalizations.of(context);
    if (total < 0) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(kitchenRepositoryProvider)
          .setPortions(widget.dish.id, widget.day, total);
      ref.invalidate(myDishesProvider);
    } catch (e) {
      if (mounted) showSnack(context, friendlyError(e, l));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _askNumber(int current) async {
    final l = AppLocalizations.of(context);
    final c = TextEditingController(text: '$current');
    final v = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.setPortions),
        content: TextField(
          controller: c,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, int.tryParse(c.text)),
            child: Text(l.save),
          ),
        ],
      ),
    );
    c.dispose();
    if (v != null) await _set(v.clamp(0, 500));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final d = widget.dish;
    final dd = d.dayOf(widget.day);
    final total = dd?.portionsTotal ?? 0;
    final repo = ref.read(kitchenRepositoryProvider);
    return Card(
      color: LokmaColors.panel,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/kitchen/dish', extra: d),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 60,
                height: 60,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: LokmaColors.aiTint,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: d.photoPath == null
                    ? const Center(
                        child: Icon(
                          Icons.add_a_photo_outlined,
                          color: LokmaColors.accentDeep,
                        ),
                      )
                    : Image.network(
                        repo.publicPhotoUrl(d.photoPath!),
                        fit: BoxFit.cover,
                      ),
              ),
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
                      formatShekels(d.priceAgorot),
                      style: const TextStyle(color: LokmaColors.terracotta),
                    ),
                    if (d.photoPath == null)
                      Text(
                        l.noPhotoYet,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: LokmaColors.accentDeep,
                        ),
                      ),
                    if (!d.allergensConfirmed)
                      Text(
                        l.allergensNotConfirmed,
                        style: const TextStyle(
                          fontSize: 11,
                          color: LokmaColors.terracotta,
                        ),
                      )
                    else if (!d.isActive)
                      Text(
                        l.dishHidden,
                        style: const TextStyle(
                          fontSize: 11,
                          color: LokmaColors.muted,
                        ),
                      )
                    else
                      Text(
                        dd == null || total == 0
                            ? l.notCooking
                            : l.portionsLeft(dd.portionsLeft, dd.portionsTotal),
                        style: const TextStyle(
                          fontSize: 12,
                          color: LokmaColors.muted,
                        ),
                      ),
                  ],
                ),
              ),
              IconButton(
                onPressed: _busy || total == 0 ? null : () => _set(total - 1),
                icon: const Icon(Icons.remove_circle_outline),
              ),
              InkWell(
                onTap: _busy ? null : () => _askNumber(total),
                child: SizedBox(
                  width: 32,
                  child: Text(
                    '$total',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              IconButton(
                onPressed: _busy ? null : () => _set(total + 1),
                icon: const Icon(Icons.add_circle_outline),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
