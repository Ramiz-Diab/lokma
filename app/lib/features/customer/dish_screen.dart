import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../core/avoid.dart';
import '../../core/errors.dart';
import '../../core/format.dart';
import '../../core/providers.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/labels.dart';
import '../../data/models.dart';
import '../../data/orders.dart';
import '../../l10n/app_localizations.dart';
import '../../data/social.dart';
import '../ai/explain_sheet.dart';
import '../orders/chat_screen.dart' show socialRepositoryProvider;
import '../orders/review_card.dart' show StarsRow;
import 'customer_providers.dart';
import 'menu_widgets.dart';

final _dishProvider = FutureProvider.autoDispose.family<MenuItem?, String>(
  (ref, id) => ref.watch(catalogRepositoryProvider).dish(id),
);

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
  // One key per checkout attempt: network retries can't create a duplicate order.
  String _idempotencyKey = const Uuid().v4();
  late DateTime _day = todayLocal().add(
    Duration(days: widget.initialDayOffset),
  );
  Fulfilment _fulfilment = Fulfilment.pickup;
  int _qty = 1;
  final _note = TextEditingController();
  final _address = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _note.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _order(MenuItem item) async {
    final l = AppLocalizations.of(context);
    if (ref.read(sessionProvider) == null) {
      showSnack(context, l.loginRequired);
      context.push('/login');
      return;
    }
    if (_fulfilment == Fulfilment.delivery && _address.text.trim().isEmpty) {
      showSnack(context, l.errAddressRequired);
      return;
    }
    setState(() => _busy = true);
    try {
      final order = await ref
          .read(orderRepositoryProvider)
          .place(
            kitchenId: item.kitchen.id,
            day: _day,
            fulfilment: _fulfilment,
            items: {item.dish.id: _qty},
            idempotencyKey: _idempotencyKey,
            note: _note.text.trim(),
            deliveryAddress: _fulfilment == Fulfilment.delivery
                ? _address.text.trim()
                : null,
          );
      ref.invalidate(myOrdersProvider);
      ref.invalidate(menuProvider);
      if (!mounted) return;
      showSnack(context, l.orderPlaced);
      context.pushReplacement('/order/${order.id}');
    } catch (e) {
      if (!mounted) return;
      // A definite server rejection (e.g. sold out) ends this attempt; a network
      // error keeps the key so a retry returns the same order if it went through.
      if (!isNetworkError(e)) _idempotencyKey = const Uuid().v4();
      showSnack(context, friendlyError(e, l));
      ref.invalidate(_dishProvider(widget.dishId));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(_dishProvider(widget.dishId));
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
    final fee = _fulfilment == Fulfilment.delivery ? k.deliveryFeeAgorot : 0;
    final total = d.priceAgorot * _qty + fee;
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
          SoftCard(
            padding: const EdgeInsets.fromLTRB(10, 10, 14, 10),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 22,
                  backgroundColor: LokmaColors.aiTint,
                  child: Icon(
                    Icons.storefront_outlined,
                    color: LokmaColors.aiInk,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        k.name,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        [k.town, if (k.bio.isNotEmpty) k.bio].join(' · '),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: LokmaColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                RatingText(
                  avg: k.ratingAvg,
                  count: k.ratingCount,
                  showCount: true,
                ),
              ],
            ),
          ),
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
          _AllergenBox(dish: d),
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
          _RecentReviews(kitchenId: k.id),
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
          Text(l.howLabel, style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          if (k.delivers)
            SegmentedButton<Fulfilment>(
              segments: [
                ButtonSegment(
                  value: Fulfilment.pickup,
                  label: Text(l.pickFromKitchen),
                ),
                ButtonSegment(
                  value: Fulfilment.delivery,
                  label: Text(
                    l.kitchenDelivers(formatShekels(k.deliveryFeeAgorot)),
                  ),
                ),
              ],
              selected: {_fulfilment},
              onSelectionChanged: (v) => setState(() => _fulfilment = v.first),
            )
          else
            Text(
              l.noDeliveryPickupOnly,
              style: const TextStyle(color: LokmaColors.muted),
            ),
          if (_fulfilment == Fulfilment.delivery) ...[
            const SizedBox(height: 10),
            TextField(
              controller: _address,
              maxLength: 300,
              decoration: InputDecoration(labelText: l.deliveryAddressLabel),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Text(
                l.quantity,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              IconButton.filledTonal(
                onPressed: _qty > 1 ? () => setState(() => _qty--) : null,
                icon: const Icon(Icons.remove),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  '$_qty',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              IconButton.filledTonal(
                // Never let the customer ask for more than what's left.
                onPressed: _qty < left ? () => setState(() => _qty++) : null,
                icon: const Icon(Icons.add),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _note,
            maxLength: 300,
            decoration: InputDecoration(
              labelText: l.noteLabel,
              hintText: l.noteHint,
            ),
          ),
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
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: BusyButton(
            label: ownKitchen
                ? l.errOwnKitchen
                : (left == 0 ? l.soldOut : l.orderCta(formatShekels(total))),
            busy: _busy,
            onPressed: left == 0 || ownKitchen ? null : () => _order(item),
          ),
        ),
      ),
    );
  }
}

class _AllergenBox extends StatelessWidget {
  final Dish dish;
  const _AllergenBox({required this.dish});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF1E6),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.warning_amber_rounded, color: Color(0xFFC2410C)),
              const SizedBox(width: 6),
              Text(
                l.allergensTitle,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // Never claim "allergen-free": only what the cook declared.
          if (dish.allergens.isEmpty)
            Text(l.noKnownAllergens)
          else
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: dish.allergens
                  .map(
                    (a) => Chip(
                      label: ChipText(a.label(l)),
                      backgroundColor: Colors.white,
                      visualDensity: VisualDensity.compact,
                    ),
                  )
                  .toList(),
            ),
          const SizedBox(height: 6),
          Text(
            l.allergyAdvice,
            style: const TextStyle(fontSize: 12, color: LokmaColors.muted),
          ),
        ],
      ),
    );
  }
}

final _kitchenReviewsProvider = FutureProvider.autoDispose
    .family<List<Review>, String>(
      (ref, kitchenId) =>
          ref.watch(socialRepositoryProvider).kitchenReviews(kitchenId),
    );

class _RecentReviews extends ConsumerWidget {
  final String kitchenId;
  const _RecentReviews({required this.kitchenId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final reviews =
        ref.watch(_kitchenReviewsProvider(kitchenId)).value ?? const [];
    final withText = reviews
        .where((r) => r.comment.isNotEmpty)
        .take(3)
        .toList();
    if (withText.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l.recentReviews,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          ...withText.map(
            (r) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  StarsRow(stars: r.stars, size: 14),
                  const SizedBox(width: 8),
                  Expanded(child: Text(r.comment)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
