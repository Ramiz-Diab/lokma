import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokma/core/theme.dart';

/// A selected chip is dark: its label must be white, or it can't be read
/// (the allergen chips in the dish editor were black on black).
void main() {
  Color labelColor(WidgetTester t, String text) => t
      .widget<RichText>(
        find
            .descendant(of: find.text(text), matching: find.byType(RichText))
            .first,
      )
      .text
      .style!
      .color!;

  testWidgets('selected chips have a white label, others a dark one', (
    t,
  ) async {
    await t.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        home: Scaffold(
          body: Wrap(
            children: [
              FilterChip(
                label: const Text('on'),
                selected: true,
                onSelected: (_) {},
              ),
              FilterChip(
                label: const Text('off'),
                selected: false,
                onSelected: (_) {},
              ),
              ChoiceChip(
                label: const Text('choice'),
                selected: true,
                onSelected: (_) {},
              ),
            ],
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(labelColor(t, 'on'), Colors.white);
    expect(labelColor(t, 'choice'), Colors.white);
    expect(labelColor(t, 'off'), isNot(Colors.white));
  });
}
