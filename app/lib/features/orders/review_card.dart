import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:lokma/core/errors.dart';
import 'package:lokma/core/theme.dart';
import 'package:lokma/core/widgets.dart';
import 'package:lokma/data/social.dart';
import 'package:lokma/l10n/app_localizations.dart';
import 'package:lokma/features/orders/chat_screen.dart';

final _reviewProvider = FutureProvider.autoDispose.family<Review?, String>(
  (ref, orderId) => ref.watch(socialRepositoryProvider).reviewFor(orderId),
);

/// Star rating + comment, shown to the customer after pickup.
class ReviewCard extends ConsumerStatefulWidget {
  final String orderId;
  const ReviewCard({super.key, required this.orderId});

  @override
  ConsumerState<ReviewCard> createState() => _ReviewCardState();
}

class _ReviewCardState extends ConsumerState<ReviewCard> {
  int _stars = 0;
  final _comment = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l = AppLocalizations.of(context);
    if (_stars == 0) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(socialRepositoryProvider)
          .submitReview(widget.orderId, _stars, _comment.text);
      ref.invalidate(_reviewProvider(widget.orderId));
      if (mounted) showSnack(context, l.thanksForReview);
    } catch (e) {
      if (mounted) showSnack(context, friendlyError(e, l));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final existing = ref.watch(_reviewProvider(widget.orderId));
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: existing.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Text(friendlyError(e, l)),
          data: (r) => r != null
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.yourReview,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    StarsRow(stars: r.stars),
                    if (r.comment.isNotEmpty) Text(r.comment),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      l.rateTitle,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(
                        5,
                        (i) => IconButton(
                          key: Key('star${i + 1}'),
                          onPressed: () => setState(() => _stars = i + 1),
                          icon: Icon(
                            i < _stars ? Icons.star : Icons.star_border,
                            color: LokmaColors.saffron,
                            size: 34,
                          ),
                        ),
                      ),
                    ),
                    TextField(
                      controller: _comment,
                      maxLength: 500,
                      maxLines: 2,
                      decoration: InputDecoration(
                        hintText: l.rateCommentHint,
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                    BusyButton(
                      label: l.submitReview,
                      busy: _busy,
                      onPressed: _stars == 0 ? null : _submit,
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class StarsRow extends StatelessWidget {
  final int stars;
  final double size;
  const StarsRow({super.key, required this.stars, this.size = 18});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: List.generate(
      5,
      (i) => Icon(
        i < stars ? Icons.star : Icons.star_border,
        color: LokmaColors.saffron,
        size: size,
      ),
    ),
  );
}
