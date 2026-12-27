import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lokma/core/avoid.dart';
import 'package:lokma/core/errors.dart';
import 'package:lokma/core/format.dart';
import 'package:lokma/core/providers.dart';
import 'package:lokma/core/theme.dart';
import 'package:lokma/core/widgets.dart';
import 'package:lokma/data/models.dart';
import 'package:lokma/data/orders.dart';
import 'package:lokma/l10n/app_localizations.dart';
import 'package:lokma/features/f1_ai_search/explain_sheet.dart';
import 'package:lokma/features/f2_cart_checkout/cart_provider.dart';
import 'package:lokma/features/f2_cart_checkout/add_to_cart.dart';
import 'package:lokma/features/menu/widgets/dish_image.dart';
import 'package:lokma/features/menu/widgets/portions_badge.dart';
import 'package:lokma/features/menu/dish_providers.dart';
import 'package:lokma/features/menu/widgets/allergen_box.dart';
import 'package:lokma/features/menu/widgets/recent_reviews.dart';
import 'package:lokma/features/menu/widgets/dish_kitchen_card.dart';
import 'package:lokma/features/menu/widgets/quantity_stepper.dart';

class DishScreen extends ConsumerStatefulWidget {
  final String dishId;
  final int initialDayOffset;
  const DishScreen({
    super.key,
    required this.dishId,
    this.initialDayOffset = 0,
  });

  @override
  ConsumerState<DishScreen> createState() => _DishScreenState();
}

class _DishScreenState extends ConsumerState<DishScreen> {
  late DateTime _day = todayLocal().add(
    Duration(days: widget.initialDayOffset),
  );
  int _qty = 1;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(dishProvider(widget.dishId));
    return async.when(
      loading: () => Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(friendlyError(e, l))),
      ),
      data: (item) => item == null
          ? Scaffold(
              appBar: AppBar(),
              body: Center(child: Text(l.errDishUnavailable)),
            )
          : _build(context, l, item),
    );
  }

  Widget _build(BuildContext context, AppLocalizations l, MenuItem item) {
    final d = item.dish;
    final k = item.kitchen;
    final days = d.days.where((x) => x.portionsTotal > 0).toList()
      ..sort((a, b) => a.day.compareTo(b.day));
    final selected = d.dayOf(_day);
    final left = selected?.portionsLeft ?? 0;
    if (_qty > left && left > 0) _qty = left;
    final total = d.priceAgorot * _qty;
    final myUid = ref.watch(sessionProvider)?.user.id;
    final ownKitchen = myUid != null && myUid == k.ownerId;

    String dayLabel(DateTime x) {
      final diff = x.difference(todayLocal()).inDays;
      if (diff == 0) return l.today;
      if (diff == 1) return l.tomorrow;
      return DateFormat.E(l.localeName).add_d().format(x);
    }

    final avoid = ref.watch(avoidProvider);
    final hits = avoidHits(d, avoid);
    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          DishImage(path: d.photoPath, height: 210, radius: 20),
          const SizedBox(height: 16),
          ScreenTitle(d.name, size: 28),
          const SizedBox(height: 4),
          Row(
            children: [
              Text(
                formatShekels(d.priceAgorot),
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: LokmaColors.accentDeep,
                ),
              ),
              const Spacer(),
              PortionsBadge(left: left),
            ],
          ),
          const SizedBox(height: 10),
          const SizedBox(height: 6),
          DishKitchenCard(kitchen: k),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(
                Icons.lock_outline,
                size: 15,
                color: LokmaColors.muted,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  l.addressPrivacyNote,
                  style: const TextStyle(
                    fontSize: 12,
                    color: LokmaColors.muted,
                  ),
                ),
              ),
            ],
          ),
          if (d.description.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              d.description,
              style: const TextStyle(fontSize: 15, height: 1.6),
            ),
          ],
          if (d.ingredients.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              '${l.ingredientsLabel}: ${d.ingredients}',
              style: const TextStyle(color: LokmaColors.muted),
            ),
          ],
          const SizedBox(height: 16),
          if (avoid.isNotEmpty) ...[
            if (hits.isNotEmpty)
              AiNote(text: l.dishWarn(joinAllergens(hits, l)), warn: true)
            else
              AiNote(text: l.dishSafe(joinAllergens(avoid, l)), warn: false),
            const SizedBox(height: 10),
          ],
          AllergenBox(dish: d),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            icon: const Icon(aiIcon, size: 18, color: LokmaColors.accent),
            label: Text(l.explainDish),
            onPressed: () => showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              builder: (_) => ExplainSheet(item: item),
            ),
          ),
          RecentReviews(kitchenId: k.id),
          const SizedBox(height: 20),
          Text(
            l.whenLabel,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: days
                .map(
                  (x) => ChoiceChip(
                    label: ChipText('${dayLabel(x.day)} (${x.portionsLeft})'),
                    selected: d.dayOf(_day)?.day == x.day,
                    onSelected: x.portionsLeft == 0
                        ? null
                        : (_) => setState(() {
                            _day = x.day;
                            _qty = 1;
                          }),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 16),
          QuantityStepper(
            qty: _qty,
            max: left,
            onChanged: (v) => setState(() => _qty = v),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(
                Icons.payments_outlined,
                size: 18,
                color: LokmaColors.olive,
              ),
              const SizedBox(width: 6),
              Text(
                l.payOnPickup,
                style: const TextStyle(color: LokmaColors.olive),
              ),
            ],
          ),
          const SizedBox(height: 24),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              BusyButton(
                key: const Key('addToCart'),
                label: ownKitchen
                    ? l.errOwnKitchen
                    : (left == 0
                          ? l.soldOut
                          : l.addToCart(formatShekels(total))),
                busy: false,
                onPressed: left == 0 || ownKitchen
                    ? null
                    : () async {
                        final added = await addToCart(
                          context,
                          ref,
                          kitchen: k,
                          day: selected!.day,
                          dish: d,
                          qty: _qty,
                          maxQty: left,
                        );
                        if (added && mounted) setState(() => _qty = 1);
                      },
              ),
              const CartBar(),
            ],
          ),
        ),
      ),
    );
  }
}
