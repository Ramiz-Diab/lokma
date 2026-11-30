import 'package:flutter/material.dart';

import '../app_state.dart';
import '../mock_ai.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';

class AddDishScreen extends StatefulWidget {
  const AddDishScreen({super.key});

  @override
  State<AddDishScreen> createState() => _AddDishScreenState();
}

class _AddDishScreenState extends State<AddDishScreen> {
  final _name = TextEditingController();
  final _notes = TextEditingController();
  final _desc = TextEditingController();
  final _price = TextEditingController();
  DishDraft? _draft;
  bool _generating = false;
  Set<Allergen> _allergens = {};
  bool _reviewed = false;
  int _portions = 6;

  @override
  void dispose() {
    for (final c in [_name, _notes, _desc, _price]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _generate() async {
    if (_name.text.trim().isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('اكتبي اسم الطبق أول')));
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _generating = true);
    await Future.delayed(const Duration(milliseconds: 1200));
    final d = MockAi.writeDescription(_name.text.trim(), _notes.text);
    if (!mounted) return;
    setState(() {
      _generating = false;
      _draft = d;
      _desc.text = d.description;
      _price.text = '${d.mid}';
      _allergens = {...d.allergens};
      _reviewed = false;
    });
  }

  bool get _canPublish =>
      _draft != null &&
      _name.text.trim().isNotEmpty &&
      _desc.text.trim().isNotEmpty &&
      int.tryParse(_price.text) != null &&
      _reviewed;

  void _publish() {
    final s = AppState.instance;
    final d = _draft!;
    s.addDish(
      Dish(
        id: s.newDishId(),
        kitchenId: AppState.myKitchenId,
        name: _name.text.trim(),
        description: _desc.text.trim(),
        price: int.parse(_price.text),
        portionsLeft: _portions,
        tomorrowLeft: _portions,
        tags: d.tags,
        allergens: _allergens,
        allergensConfirmed: true,
        emoji: d.emoji,
        color: const Color(0xFFFCE3C8),
        ingredients: _notes.text.trim().isEmpty
            ? [_name.text.trim()]
            : [_notes.text.trim()],
      ),
    );
    Navigator.pop(context);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('انضاف الطبق لمنيو اليوم ✓')));
  }

  @override
  Widget build(BuildContext context) {
    final d = _draft;
    return Scaffold(
      appBar: AppBar(title: const Text('طبق جديد')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _name,
            onChanged: (_) => setState(() {}),
            decoration: _dec('اسم الطبق', 'مثلاً: محشي كوسا ولبن'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _notes,
            maxLines: 2,
            decoration: _dec(
              'كلمتين عن الطبق (اختياري)',
              'شو فيه؟ شو بيميّزه؟ مثلاً: بلبن بلدي ونعنع',
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 52,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: LokmaColors.aiPurple,
              ),
              onPressed: _generating ? null : _generate,
              icon: const Text('✨', style: TextStyle(fontSize: 18)),
              label: Text(
                _generating
                    ? 'عم بكتب...'
                    : d == null
                    ? 'اكتبلي وصف واقترح سعر'
                    : 'اكتب من جديد',
              ),
            ),
          ),
          if (_generating)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Center(
                child: CircularProgressIndicator(color: LokmaColors.aiPurple),
              ),
            ),
          if (d != null && !_generating) ...[
            const SizedBox(height: 12),
            AiPanel(
              title: 'الوصف المقترح (فيكي تعدّليه)',
              child: TextField(
                controller: _desc,
                maxLines: null,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            AiPanel(
              title: 'السعر المقترح',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${d.low}–${d.high} ₪ للصحن',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    d.priceReason,
                    style: const TextStyle(fontSize: 12, height: 1.5),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: 160,
                    child: TextField(
                      controller: _price,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        labelText: 'سعرك',
                        suffixText: '₪',
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF4DC),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        color: Color(0xFFB7791F),
                      ),
                      SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'مسببات الحساسية: لازم تأكّديها إنتي',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'الـAI اقترح اللي عليهم ✨. شيلي أو زيدي حسب المكوّنات الحقيقية.',
                    style: TextStyle(fontSize: 12),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: Allergen.values.map((a) {
                      final suggested = d.allergens.contains(a);
                      return FilterChip(
                        label: Text(
                          '${suggested ? "✨ " : ""}${allergenLabels[a]}',
                        ),
                        selected: _allergens.contains(a),
                        onSelected: (v) => setState(() {
                          v ? _allergens.add(a) : _allergens.remove(a);
                          _reviewed = false;
                        }),
                      );
                    }).toList(),
                  ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _reviewed,
                    onChanged: (v) => setState(() => _reviewed = v ?? false),
                    title: const Text('راجعت القائمة وهي صحيحة لهالطبق'),
                    controlAffinity: ListTileControlAffinity.leading,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Text(
                  'كم صحن بتحضّري اليوم؟',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const Spacer(),
                IconButton(
                  onPressed: _portions > 1
                      ? () => setState(() => _portions--)
                      : null,
                  icon: const Icon(Icons.remove_circle_outline),
                ),
                Text(
                  '$_portions',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                IconButton(
                  onPressed: () => setState(() => _portions++),
                  icon: const Icon(Icons.add_circle_outline),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 54,
              child: FilledButton(
                onPressed: _canPublish ? _publish : null,
                child: Text(
                  _reviewed ? 'انشري الطبق' : 'أكّدي مسببات الحساسية أول',
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ],
      ),
    );
  }

  InputDecoration _dec(String label, String hint) => InputDecoration(
    labelText: label,
    hintText: hint,
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
  );
}
