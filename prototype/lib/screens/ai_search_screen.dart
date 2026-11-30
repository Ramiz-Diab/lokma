import 'package:flutter/material.dart';

import '../app_state.dart';
import '../mock_ai.dart';
import '../theme.dart';
import '../widgets.dart';
import 'dish_detail_screen.dart';

class AiSearchScreen extends StatefulWidget {
  final String initialQuery;
  const AiSearchScreen({super.key, this.initialQuery = ''});

  @override
  State<AiSearchScreen> createState() => _AiSearchScreenState();
}

class _AiSearchScreenState extends State<AiSearchScreen> {
  late final TextEditingController _c = TextEditingController(
    text: widget.initialQuery,
  );
  bool _thinking = false;
  AiIntent? _intent;
  List<AiResult> _results = [];

  @override
  void initState() {
    super.initState();
    if (widget.initialQuery.isNotEmpty) _run();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _run() async {
    if (_c.text.trim().isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() => _thinking = true);
    await Future.delayed(const Duration(milliseconds: 900));
    final s = AppState.instance;
    final intent = MockAi.parse(_c.text);
    final results = MockAi.search(
      intent,
      s.dishes,
      (d) => s.kitchenOf(d).rating,
    );
    if (!mounted) return;
    setState(() {
      _thinking = false;
      _intent = intent;
      _results = results;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [Text('اسأل لُقمة'), SizedBox(width: 8), AiBadge()],
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              controller: _c,
              autofocus: widget.initialQuery.isEmpty,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _run(),
              decoration: InputDecoration(
                hintText: 'مثلاً: بدي إشي خفيف وصحي بأقل من 40 شيكل',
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
          Expanded(child: _body()),
        ],
      ),
    );
  }

  Widget _body() {
    if (_thinking) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: LokmaColors.aiPurple),
            SizedBox(height: 14),
            Text(
              'لُقمة عم تدوّرلك بين المطابخ...',
              style: TextStyle(color: LokmaColors.aiPurple),
            ),
          ],
        ),
      );
    }
    final it = _intent;
    if (it == null) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          'اكتب شو بدك بكلماتك، زي ما بتحكي مع صاحبك:\n\n• "بدي إشي خفيف وصحي بأقل من 40 شيكل"\n• "غدا مشبع للعيلة، بلدي"\n• "حلو بدون مكسرات، ابني عنده حساسية"',
          style: TextStyle(fontSize: 15, height: 1.8, color: LokmaColors.muted),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      children: [
        AiPanel(
          title: 'فهمت إنك بدك:',
          child: it.understood.isEmpty
              ? const Text(
                  'ما لقطت تفاصيل محددة، فهاي الأطباق المتوفّرة حواليك.',
                )
              : Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: it.understood
                      .map(
                        (u) => Chip(
                          label: Text(u),
                          backgroundColor: Colors.white,
                          side: BorderSide(
                            color: LokmaColors.aiPurple.withValues(alpha: 0.3),
                          ),
                        ),
                      )
                      .toList(),
                ),
        ),
        const SizedBox(height: 8),
        if (_results.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'ما لقيت إشي بهالمواصفات اليوم 😕\nجرّب ترفع الميزانية شوي، أو تشيل شرط واحد.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, height: 1.7),
            ),
          )
        else ...[
          Text(
            'لقيتلك ${_results.length} أطباق:',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          ..._results.map(
            (r) => DishCard(
              dish: r.dish,
              reasons: r.reasons,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => DishDetailScreen(dish: r.dish),
                ),
              ),
            ),
          ),
        ],
        const SizedBox(height: 24),
      ],
    );
  }
}
