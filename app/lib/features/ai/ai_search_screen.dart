import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/errors.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/ai.dart';
import '../../data/labels.dart';
import '../../data/models.dart';
import '../../data/orders.dart';
import '../../l10n/app_localizations.dart';
import '../customer/customer_providers.dart';
import '../customer/menu_widgets.dart';
import 'ai_widgets.dart';

class AiSearchScreen extends ConsumerStatefulWidget {
  final String initialQuery;
  const AiSearchScreen({super.key, this.initialQuery = ''});

  @override
  ConsumerState<AiSearchScreen> createState() => _AiSearchScreenState();
}

class _AiSearchScreenState extends ConsumerState<AiSearchScreen> {
  late final _c = TextEditingController(text: widget.initialQuery);
  bool _busy = false;
  String? _error;
  AiSearchResult? _result;
  List<(MenuItem, AiRanked)> _items = const [];

  @override
  void initState() {
    super.initState();
    if (widget.initialQuery.trim().isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _run());
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _run() async {
    final q = _c.text.trim();
    if (q.isEmpty || _busy) return;
    final l = AppLocalizations.of(context);
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final day = todayLocal().add(Duration(days: ref.read(menuDayProvider)));
      final (res, menu) = await (
        ref.read(aiRepositoryProvider).search(q, day),
        ref.read(catalogRepositoryProvider).menuFor(day),
      ).wait;
      final byId = {for (final m in menu) m.dish.id: m};
      setState(() {
        _result = res;
        _items = [
          for (final r in res.results)
            if (byId[r.dishId] != null) (byId[r.dishId]!, r),
        ];
      });
    } catch (e) {
      setState(() => _error = friendlyError(e, l));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final day = todayLocal().add(Duration(days: ref.watch(menuDayProvider)));
    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l.askLokma),
            const SizedBox(width: 8),
            const AiBadge(),
          ],
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              key: const Key('aiSearchField'),
              controller: _c,
              autofocus: widget.initialQuery.isEmpty,
              maxLength: 300,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _run(),
              decoration: InputDecoration(
                hintText: l.searchHint,
                counterText: '',
                filled: true,
                fillColor: Colors.white,
                prefixIcon: const Padding(
                  padding: EdgeInsets.all(12),
                  child: Text('✨', style: TextStyle(fontSize: 18)),
                ),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.send, color: LokmaColors.aiPurple),
                  onPressed: _run,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),
          Expanded(child: _body(l, day)),
        ],
      ),
    );
  }

  Widget _body(AppLocalizations l, DateTime day) {
    if (_busy) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(color: LokmaColors.aiPurple),
            const SizedBox(height: 14),
            Text(
              l.searchThinking,
              style: const TextStyle(color: LokmaColors.aiPurple),
            ),
          ],
        ),
      );
    }
    if (_error != null) return Center(child: Text(_error!));
    final res = _result;
    if (res == null) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            l.searchExamples,
            style: const TextStyle(color: LokmaColors.muted),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [l.exLight, l.exHearty, l.exSweet, l.exVeg]
                .map(
                  (e) => ActionChip(
                    label: Text(e),
                    onPressed: () {
                      _c.text = e;
                      _run();
                    },
                  ),
                )
                .toList(),
          ),
        ],
      );
    }
    final it = res.intent;
    final chips = <String>[
      if (it.maxPriceAgorot != null)
        l.maxPrice(formatShekels(it.maxPriceAgorot!)),
      ...it.tags.map((t) => t.label(l)),
      ...it.excludeAllergens
          .where(
            (a) =>
                a != Allergen.peanuts ||
                !it.excludeAllergens.contains(Allergen.treeNuts),
          )
          .map((a) => l.rWithout(a.label(l))),
      ...it.keywords,
    ];
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      children: [
        AiPanel(
          title: l.understoodTitle,
          usedModel: res.usedModel,
          child: chips.isEmpty
              ? Text(l.understoodNothing)
              : Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: chips
                      .map(
                        (c) => Chip(
                          label: Text(c),
                          backgroundColor: Colors.white,
                          side: BorderSide(
                            color: LokmaColors.aiPurple.withValues(alpha: 0.3),
                          ),
                        ),
                      )
                      .toList(),
                ),
        ),
        const SizedBox(height: 4),
        if (_items.isEmpty)
          Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              l.noResults,
              textAlign: TextAlign.center,
              style: const TextStyle(height: 1.6),
            ),
          )
        else ...[
          Text(
            l.foundN(_items.length),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          ..._items.map(
            (e) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MenuDishCard(
                  item: e.$1,
                  day: day,
                  onTap: () => context.push(
                    '/dish/${e.$1.dish.id}?day=${ref.read(menuDayProvider)}',
                  ),
                ),
                Padding(
                  padding: const EdgeInsetsDirectional.only(
                    start: 12,
                    bottom: 8,
                  ),
                  child: Wrap(
                    spacing: 10,
                    children: e.$2.reasons
                        .map((r) => reasonText(r, l))
                        .where((s) => s.isNotEmpty)
                        .map(
                          (s) => Text(
                            s,
                            style: const TextStyle(
                              fontSize: 12,
                              color: LokmaColors.aiPurple,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 24),
      ],
    );
  }
}
