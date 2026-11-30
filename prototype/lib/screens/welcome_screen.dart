import 'package:flutter/material.dart';

import '../theme.dart';
import '../widgets.dart';
import 'cook_shell.dart';
import 'customer_shell.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: 480,
                  minHeight: box.maxHeight,
                ),
                child: IntrinsicHeight(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const PrototypeBanner(),
                        const Spacer(),
                        const Text(
                          '🍲',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 64),
                        ),
                        const Text(
                          'لُقمة',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 48,
                            fontWeight: FontWeight.w900,
                            color: LokmaColors.terracotta,
                          ),
                        ),
                        const Text(
                          'أكل بيتي طازة من مطابخ حواليك',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 18,
                            color: LokmaColors.ink,
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Center(
                          child: AiBadge(label: 'مع ذكاء اصطناعي بيساعدك'),
                        ),
                        const Spacer(),
                        _RoleCard(
                          emoji: '🛍️',
                          title: 'بدي أطلب أكل',
                          subtitle: 'اكتب شو نفسك فيه، ولُقمة بتلاقيلك',
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const CustomerShell(),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        _RoleCard(
                          emoji: '👩‍🍳',
                          title: 'أنا بطبخ وببيع',
                          subtitle: 'اعرضي أطباقك، والـAI بيساعدك بالوصف والسعر والكميات',
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const CookShell(),
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  final String emoji, title, subtitle;
  final VoidCallback onTap;
  const _RoleCard({
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 36)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(color: LokmaColors.muted),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_left, color: LokmaColors.muted),
            ],
          ),
        ),
      ),
    );
  }
}
