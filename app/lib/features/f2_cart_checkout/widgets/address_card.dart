import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lokma/core/theme.dart';
import 'package:lokma/core/widgets.dart';
import 'package:lokma/data/orders.dart';
import 'package:lokma/l10n/app_localizations.dart';
import 'package:lokma/features/f2_cart_checkout/order_providers.dart';

class AddressCard extends ConsumerWidget {
  final String orderId;
  final OrderStatus status;
  const AddressCard({super.key, required this.orderId, required this.status});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final addr = ref.watch(pickupAddressProvider((orderId, status))).value;
    if (addr == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: SoftCard(
        child: Row(
          children: [
            const Icon(Icons.location_on_outlined, color: LokmaColors.accent),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l.pickupAddress,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text(addr),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
