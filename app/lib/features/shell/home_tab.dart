import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lokma/core/avoid.dart';
import 'package:lokma/core/format.dart';
import 'package:lokma/core/providers.dart';
import 'package:lokma/core/theme.dart';
import 'package:lokma/core/widgets.dart';
import 'package:lokma/data/labels.dart';
import 'package:lokma/data/models.dart';
import 'package:lokma/l10n/app_localizations.dart';
import 'package:lokma/features/f1_ai_search/ai_picks_section.dart';
import 'package:lokma/features/f2_cart_checkout/cart_provider.dart';
import 'package:lokma/features/menu/menu_providers.dart';
import 'package:lokma/features/f3_nearby_kitchens/nearby_kitchens_section.dart';
import 'package:lokma/features/menu/menu_section.dart';
import 'package:lokma/features/kitchen/kitchen_providers.dart';
import 'package:lokma/features/shell/widgets/start_kitchen_card.dart';

class HomeTab extends ConsumerWidget {
  final void Function([String q]) onAsk;
  final VoidCallback onProfile;
  const HomeTab({super.key, required this.onAsk, required this.onProfile});

  static const _cats = [
    DishTag.light,
    DishTag.hearty,
    DishTag.traditional,
    DishTag.vegetarian,
    DishTag.sweet,
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final avoid = ref.watch(avoidProvider);
    final tag = ref.watch(homeTagProvider);
    final cheap = ref.watch(homeCheapProvider);
    final signedIn = ref.watch(sessionProvider) != null;
    final hasKitchen = ref.watch(myKitchenProvider).value != null;
    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(menuProvider);
        await ref.read(menuProvider.future);
      },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        children: [
          Row(
            children: [
              LokmaLogo(name: l.appName),
              const Spacer(),
              const CartButton(),
            ],
          ),
          const SizedBox(height: 4),
          const Align(
            alignment: AlignmentDirectional.centerStart,
            child: TownButton(),
          ),
          const SizedBox(height: 10),
          ScreenTitle(l.homeAskTitle),
          const SizedBox(height: 12),
          Material(
            color: LokmaColors.field,
            shape: const StadiumBorder(
              side: BorderSide(color: LokmaColors.line),
            ),
            child: InkWell(
              key: const Key('homeAiSearch'),
              customBorder: const StadiumBorder(),
              onTap: () => onAsk(),
              child: SizedBox(
                height: 52,
                child: Row(
                  children: [
                    const SizedBox(width: 16),
                    const Icon(Icons.search, color: LokmaColors.muted),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        l.homeSearchHint,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: LokmaColors.muted,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsetsDirectional.only(end: 12),
                      child: AiBadge(),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Material(
              color: LokmaColors.aiTintSoft,
              shape: const StadiumBorder(),
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: signedIn ? onProfile : () => context.push('/login'),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.shield_outlined,
                        size: 16,
                        color: LokmaColors.aiInk,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          avoid.isEmpty
                              ? l.avoidChipNone
                              : l.avoidChip(joinAllergens(avoid, l)),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: LokmaColors.aiInk,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        l.edit,
                        style: const TextStyle(
                          color: LokmaColors.aiInk,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          decoration: TextDecoration.underline,
                          decorationColor: LokmaColors.aiInk,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final t in <DishTag?>[null, ..._cats])
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      label: ChipText(t == null ? l.allFilter : t.label(l)),
                      selected: tag == t,
                      onSelected: (_) =>
                          ref.read(homeTagProvider.notifier).set(t),
                    ),
                  ),
                FilterChip(
                  key: const Key('cheapChip'),
                  label: ChipText(l.upToPrice(formatShekels(cheapLimitAgorot))),
                  selected: cheap,
                  onSelected: (_) =>
                      ref.read(homeCheapProvider.notifier).toggle(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const AiPicksSection(),
          const SizedBox(height: 24),
          const DayChips(),
          const SizedBox(height: 16),
          const NearbyKitchensSection(),
          const SizedBox(height: 16),
          SectionTitle(l.cooksMenuToday),
          const SizedBox(height: 10),
          const MenuSection(),
          if (!hasKitchen) ...[
            const SizedBox(height: 16),
            StartKitchenCard(signedIn: signedIn),
          ],
        ],
      ),
    );
  }
}
