import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:lokma/core/avoid.dart';
import 'package:lokma/core/errors.dart';
import 'package:lokma/core/search.dart';
import 'package:lokma/core/theme.dart';
import 'package:lokma/core/widgets.dart';
import 'package:lokma/data/ai.dart';
import 'package:lokma/data/models.dart';
import 'package:lokma/data/orders.dart';
import 'package:lokma/l10n/app_localizations.dart';
import 'package:lokma/features/menu/menu_providers.dart';
import 'package:lokma/features/f1_ai_search/widgets/ai_panel.dart';
import 'package:lokma/features/f1_ai_search/widgets/ai_result_card.dart';
import 'package:lokma/features/f1_ai_search/widgets/chat_bubble.dart';
import 'package:lokma/features/f1_ai_search/widgets/understood_panel.dart';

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
      // Both run at once. Awaited one by one, so a menu error arrives as it is
      // (waiting on the pair would wrap it and hide "no internet").
      final menu = await ref.read(catalogRepositoryProvider).menuFor(day);
      final aiRes = await ai;
      if (!mounted) return; // the customer left the screen meanwhile
      final res = aiRes ?? fallbackSearch(menu, q);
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
      if (mounted) setState(() => _error = friendlyError(e, l));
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

  Widget _body(AppLocalizations l, DateTime day, Set<Allergen> avoid) {
    final children = <Widget>[];
    if (_asked.isNotEmpty) children.add(ChatBubble(_asked, me: true));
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
      children.add(ChatBubble(_error!, me: false));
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
    final shown = _items.where((e) => isSafeFor(e.$1.dish, avoid)).toList();
    final hidden = _items.length - shown.length;
    return [
      UnderstoodPanel(result: res),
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
        ChatBubble(l.noResults, me: false)
      else ...[
        ChatBubble(l.foundN(shown.length), me: false),
        for (final e in shown) AiResultCard(item: e.$1, ranked: e.$2, day: day),
      ],
    ];
  }
}
