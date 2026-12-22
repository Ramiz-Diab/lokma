import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/avoid.dart';
import '../../core/errors.dart';
import '../../core/format.dart';
import '../../core/search.dart';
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

/// "Ask AI": natural-language search over today's menus. Dishes with anything
/// the customer avoids are never shown, and the screen says how many it hid.
class AiSearchScreen extends ConsumerStatefulWidget {
  final String initialQuery;

  /// True inside the bottom-bar tab (no back button).
  final bool embedded;
  const AiSearchScreen({
    super.key,
    this.initialQuery = '',
    this.embedded = false,
  });

  @override
  ConsumerState<AiSearchScreen> createState() => _AiSearchScreenState();
}

class _AiSearchScreenState extends ConsumerState<AiSearchScreen> {
  late final _c = TextEditingController(text: widget.initialQuery);
  bool _busy = false;
  String? _error;
  String _asked = '';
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
    if (q.length < minSearchChars || _busy) return;
    final l = AppLocalizations.of(context);
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
      _asked = q;
    });
    try {
      final day = todayLocal().add(Duration(days: ref.read(menuDayProvider)));
      // If the AI service fails, fall back to a keyword search (US-2).
      final ai = ref
          .read(aiRepositoryProvider)
          .search(q, day)
          .then<AiSearchResult?>((r) => r, onError: (_) => null);
      final (aiRes, menu) = await (
        ai,
        ref.read(catalogRepositoryProvider).menuFor(day),
      ).wait;
      final res =
          aiRes ??
          AiSearchResult(false, const AiIntent(), keywordSearch(menu, q));
      final byId = {for (final m in menu) m.dish.id: m};
      setState(() {
        _result = res;
        _items = [
          for (final r in res.results)
            if (byId[r.dishId] != null) (byId[r.dishId]!, r),
        ];
        _c.clear();
      });
    } catch (e) {
      setState(() => _error = friendlyError(e, l));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _send(String q) {
    _c.text = q;
    _run();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final day = todayLocal().add(Duration(days: ref.watch(menuDayProvider)));
    final avoid = ref.watch(avoidProvider);
    final header = Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ScreenTitle(l.tabAsk),
          const SizedBox(height: 4),
          Text(
            avoid.isEmpty
                ? l.searchExamples
                : l.askSub(joinAllergens(avoid, l)),
            style: const TextStyle(fontSize: 13, color: LokmaColors.muted),
          ),
        ],
      ),
    );
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header,
        Expanded(child: _body(l, day, avoid)),
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            children: [
              for (final e in [l.exLight, l.exHearty, l.exSweet, l.exVeg])
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8, bottom: 6),
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 36),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      foregroundColor: const Color(0xFF3D3D3D),
                      textStyle: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    onPressed: _busy ? null : () => _send(e),
                    child: Text(e),
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  key: const Key('aiSearchField'),
                  controller: _c,
                  autofocus: !widget.embedded && widget.initialQuery.isEmpty,
                  maxLength: 300,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _run(),
                  decoration: InputDecoration(
                    hintText: l.searchHint,
                    counterText: '',
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 14,
                    ),
                    border: const OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(24)),
                      borderSide: BorderSide(color: LokmaColors.line),
                    ),
                    enabledBorder: const OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(24)),
                      borderSide: BorderSide(color: LokmaColors.line),
                    ),
                    focusedBorder: const OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(24)),
                      borderSide: BorderSide(
                        color: LokmaColors.accentDeep,
                        width: 2,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: _c,
                builder: (context, v, _) => IconButton.filled(
                  key: const Key('aiSearchSend'),
                  tooltip: l.tabAsk,
                  style: IconButton.styleFrom(
                    backgroundColor: LokmaColors.ink,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(48, 48),
                  ),
                  onPressed: _busy || v.text.trim().length < minSearchChars
                      ? null
                      : _run,
                  icon: const Icon(Icons.send_rounded, size: 20),
                ),
              ),
            ],
          ),
        ),
      ],
    );
    if (widget.embedded) return body;
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(top: false, child: body),
    );
  }

  Widget _bubble(String text, {required bool me}) => Align(
    alignment: me
        ? AlignmentDirectional.centerEnd
        : AlignmentDirectional.centerStart,
    child: Container(
      constraints: const BoxConstraints(maxWidth: 300),
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: me ? LokmaColors.ink : LokmaColors.aiTint,
        borderRadius: BorderRadiusDirectional.only(
          topStart: const Radius.circular(20),
          topEnd: const Radius.circular(20),
          bottomStart: Radius.circular(me ? 20 : 6),
          bottomEnd: Radius.circular(me ? 6 : 20),
        ),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: me ? Colors.white : LokmaColors.ink,
          fontSize: 15,
          height: 1.4,
        ),
      ),
    ),
  );

  Widget _body(AppLocalizations l, DateTime day, Set<Allergen> avoid) {
    final children = <Widget>[];
    if (_asked.isNotEmpty) children.add(_bubble(_asked, me: true));
    if (_busy) {
      children.add(
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: LokmaColors.aiTint,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Text(
              l.searchThinking,
              style: const TextStyle(
                color: LokmaColors.aiInk,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      );
    } else if (_error != null) {
      children.add(_bubble(_error!, me: false));
    } else if (_result != null) {
      children.addAll(_answer(l, day, avoid, _result!));
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
      children: children,
    );
  }

  List<Widget> _answer(
    AppLocalizations l,
    DateTime day,
    Set<Allergen> avoid,
    AiSearchResult res,
  ) {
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
      // Fish is also an allergen: don't show "without fish" twice.
      ...it.excludeTags
          .where(
            (t) =>
                t != DishTag.fish ||
                !it.excludeAllergens.contains(Allergen.fish),
          )
          .map((t) => l.rWithout(t.label(l))),
      ...it.keywords,
    ];
    final shown = _items.where((e) => isSafeFor(e.$1.dish, avoid)).toList();
    final hidden = _items.length - shown.length;
    return [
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
                      (c) => Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          c,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
      ),
      const SizedBox(height: 6),
      if (!res.usedModel) ...[
        AiNote(
          key: const Key('smartSearchFallback'),
          text: l.smartSearchFallback,
          warn: false,
        ),
        const SizedBox(height: 10),
      ],
      if (hidden > 0) ...[
        AiNote(text: l.askHidden(hidden, joinAllergens(avoid, l)), warn: false),
        const SizedBox(height: 10),
      ],
      if (shown.isEmpty)
        _bubble(l.noResults, me: false)
      else ...[
        _bubble(l.foundN(shown.length), me: false),
        for (final e in shown)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MenuDishCard(
                item: e.$1,
                day: day,
                onTap: () => context.push(
                  '/dish/${e.$1.dish.id}?day=${ref.read(menuDayProvider)}',
                ),
              ),
              if (e.$2.reasons.isNotEmpty)
                Padding(
                  padding: const EdgeInsetsDirectional.only(
                    start: 4,
                    bottom: 10,
                  ),
                  child: Row(
                    children: [
                      const Icon(aiIcon, size: 14, color: LokmaColors.accent),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          e.$2.reasons
                              .map((r) => reasonText(r, l))
                              .where((s) => s.isNotEmpty)
                              .join(' · '),
                          style: const TextStyle(
                            fontSize: 12,
                            color: LokmaColors.accentDeep,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
      ],
    ];
  }
}
