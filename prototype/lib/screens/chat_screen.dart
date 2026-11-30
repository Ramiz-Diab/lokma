import 'package:flutter/material.dart';

import '../models.dart';
import '../theme.dart';

class _Msg {
  final bool mine;
  final String text;
  _Msg(this.mine, this.text);
}

/// شات وهمي. [mine]=true يعني أنا الزبون وبحكي مع المطبخ.
class ChatScreen extends StatefulWidget {
  final Kitchen kitchen;
  final bool mine;
  final String? otherName;
  const ChatScreen({
    super.key,
    required this.kitchen,
    this.mine = true,
    this.otherName,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _c = TextEditingController();
  late final List<_Msg> _msgs = [
    _Msg(
      false,
      widget.mine
          ? 'أهلا وسهلا! طلبك وصلني، بحضّرلك ياه طازة 🌸'
          : 'مرحبا، الطلب جاهز الساعة كم تقريباً؟',
    ),
  ];
  static const _replies = [
    'أكيد، ولا يهمك 👍',
    'بيكون جاهز كمان نص ساعة إن شاء الله',
    'تمام، بستنّاك',
  ];
  int _r = 0;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _send() {
    final t = _c.text.trim();
    if (t.isEmpty) return;
    setState(() => _msgs.add(_Msg(true, t)));
    _c.clear();
    Future.delayed(const Duration(milliseconds: 1200), () {
      if (!mounted) return;
      setState(() => _msgs.add(_Msg(false, _replies[_r++ % _replies.length])));
    });
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.mine
        ? widget.kitchen.name
        : (widget.otherName ?? 'زبون');
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(8),
            color: const Color(0xFFEFF6EC),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.lock_outline, size: 14, color: LokmaColors.olive),
                SizedBox(width: 4),
                Text(
                  'أرقام التلفون مخفية، والحكي بس من جوّا لُقمة',
                  style: TextStyle(fontSize: 12, color: LokmaColors.olive),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(12),
              children: _msgs
                  .map(
                    (m) => Align(
                      alignment: m.mine
                          ? AlignmentDirectional.centerEnd
                          : AlignmentDirectional.centerStart,
                      child: Container(
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        constraints: const BoxConstraints(maxWidth: 280),
                        decoration: BoxDecoration(
                          color: m.mine ? LokmaColors.terracotta : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          m.text,
                          style: TextStyle(
                            color: m.mine ? Colors.white : LokmaColors.ink,
                          ),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _c,
                      onSubmitted: (_) => _send(),
                      decoration: InputDecoration(
                        hintText: 'اكتب رسالة...',
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  IconButton.filled(
                    onPressed: _send,
                    icon: const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
