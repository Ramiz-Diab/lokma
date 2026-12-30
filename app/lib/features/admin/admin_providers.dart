import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lokma/data/admin.dart';
import 'package:lokma/features/admin/report_sheet.dart';

final overviewProvider = FutureProvider.autoDispose<AdminOverview>(
  (ref) => ref.watch(adminRepositoryProvider).overview(),
);

final kitchensProvider = FutureProvider.autoDispose<List<AdminKitchen>>(
  (ref) => ref.watch(adminRepositoryProvider).kitchens(),
);

class _ShowResolved extends Notifier<bool> {
  @override
  bool build() => false;
  void toggle() => state = !state;
}

final showResolvedProvider = NotifierProvider<_ShowResolved, bool>(
  _ShowResolved.new,
);

final reportsProvider = FutureProvider.autoDispose<List<ProblemReport>>(
  (ref) => ref
      .watch(adminRepositoryProvider)
      .reports(includeResolved: ref.watch(showResolvedProvider)),
);
