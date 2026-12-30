import 'package:flutter/material.dart';

import 'package:lokma/core/theme.dart';

/// One message in the "Ask AI" chat: the customer's question ([me]) or the AI's reply.
class ChatBubble extends StatelessWidget {
  final String text;
  final bool me;
  const ChatBubble(this.text, {super.key, required this.me});

  @override
  Widget build(BuildContext context) {
    return Align(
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
  }
}
