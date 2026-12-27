import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lokma/core/providers.dart';
import 'package:lokma/core/theme.dart';

class DishImage extends ConsumerWidget {
  final String? path;
  final double? height;
  final double? width;
  final double radius;
  const DishImage({
    super.key,
    this.path,
    this.height,
    this.width,
    this.radius = 16,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final url = path == null
        ? null
        : ref.watch(backendProvider).photoUrl(path!);
    final placeholder = Center(
      child: Icon(
        Icons.ramen_dining_outlined,
        color: LokmaColors.aiInk.withValues(alpha: 0.55),
        size: ((height ?? 60) * 0.4).clamp(18, 56).toDouble(),
      ),
    );
    return Container(
      height: height,
      width: width,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: LokmaColors.aiTint,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: url == null
          ? placeholder
          : Image.network(
              url,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => placeholder,
            ),
    );
  }
}
