import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:lokma/core/geo.dart';
import 'package:lokma/core/theme.dart';
import 'package:lokma/core/widgets.dart';
import 'package:lokma/data/models.dart';
import 'package:lokma/l10n/app_localizations.dart';
import 'package:lokma/features/menu/menu_providers.dart';
import 'package:lokma/features/menu/widgets/dish_image.dart';
import 'package:lokma/features/menu/widgets/rating_text.dart';

/// "Kitchens near you": kitchens with portions left on the chosen day, nearest
/// first, inside the radius (PRD FR-7, screen S-03).
class NearbyKitchensSection extends ConsumerWidget {
  const NearbyKitchensSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final menu = ref.watch(menuProvider).value;
    if (menu == null) return const SizedBox.shrink();
    final day = todayLocal().add(Duration(days: ref.watch(menuDayProvider)));
    final town = ref.watch(browseTownProvider);
    final radius = ref.watch(radiusProvider);
    final tag = ref.watch(homeTagProvider);
    final cheap = ref.watch(homeCheapProvider);
    final list = nearbyKitchens(
      menu,
      day,
      town: town,
      radiusKm: radius,
      keep: (m) => passesHomeFilters(m, tag: tag, cheap: cheap),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(l.nearbyKitchens),
        const SizedBox(height: 4),
        if (town == null)
          Text(
            l.townUnknownHint,
            style: const TextStyle(fontSize: 13, color: LokmaColors.muted),
          ),
        const SizedBox(height: 8),
        if (list.isEmpty && town != null)
          SoftCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.noKitchensInRadius(formatKm(radius))),
                if (radius < widerRadiusKm)
                  TextButton(
                    key: const Key('widenRadius'),
                    onPressed: () => ref.read(radiusProvider.notifier).widen(),
                    child: Text(l.widenRadius(formatKm(widerRadiusKm))),
                  ),
              ],
            ),
          )
        else
          for (final k in list) _KitchenRow(entry: k),
      ],
    );
  }
}

class _KitchenRow extends StatelessWidget {
  final NearbyKitchen entry;
  const _KitchenRow({required this.entry});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final k = entry.kitchen;
    final km = entry.distanceKm;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SoftCard(
        key: Key('kitchen_${k.id}'),
        padding: const EdgeInsets.all(10),
        onTap: () => context.push('/kitchens/${k.id}'),
        child: Row(
          children: [
            DishImage(path: k.photoPath, width: 56, height: 56, radius: 14),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    k.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    [
                      if (km != null) l.kmAway(formatKm(km)),
                      k.town,
                      l.dishesCount(entry.dishesAvailable),
                    ].join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: LokmaColors.muted,
                    ),
                  ),
                ],
              ),
            ),
            RatingText(avg: k.ratingAvg, count: k.ratingCount),
            const SizedBox(width: 4),
            const Icon(
              Icons.chevron_right,
              color: LokmaColors.subtle,
              textDirection: TextDirection.ltr,
            ),
          ],
        ),
      ),
    );
  }
}

/// The town distances are measured from. Tapping opens a town picker, which
/// also serves guests and anyone who hasn't set a town.
class TownButton extends ConsumerWidget {
  const TownButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final town = ref.watch(browseTownProvider);
    return InkWell(
      key: const Key('townButton'),
      borderRadius: BorderRadius.circular(12),
      onTap: () => pickTown(context, ref),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.location_on_outlined,
              size: 18,
              color: LokmaColors.accent,
            ),
            const SizedBox(width: 4),
            Text(
              town ?? l.chooseTown,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            const Icon(Icons.arrow_drop_down, size: 20),
          ],
        ),
      ),
    );
  }
}

Future<void> pickTown(BuildContext context, WidgetRef ref) async {
  final l = AppLocalizations.of(context);
  final current = ref.read(browseTownProvider);
  final picked = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (c) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text(
              l.chooseTown,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
          ),
          for (final t in launchTowns)
            ListTile(
              title: Text(t),
              trailing: t == current ? const Icon(Icons.check) : null,
              onTap: () => Navigator.pop(c, t),
            ),
        ],
      ),
    ),
  );
  if (picked != null) ref.read(browseTownProvider.notifier).set(picked);
}
