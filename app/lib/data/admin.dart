import 'package:lokma/core/backend.dart';

import 'package:lokma/data/models.dart';

enum ReportReason {
  foodQuality('food_quality'),
  allergy('allergy'),
  noShow('no_show'),
  late('late'),
  behaviour('behaviour'),
  hygiene('hygiene'),
  other('other');

  final String db;
  const ReportReason(this.db);
  static ReportReason fromDb(String s) => values.firstWhere((r) => r.db == s);
}

class ProblemReport {
  final String id;
  final String? orderId;
  final int? orderNumber;
  final String? kitchenName;
  final ReportReason reason;
  final String body;
  final bool resolved;
  final String adminNote;
  final DateTime createdAt;

  const ProblemReport({
    required this.id,
    required this.orderId,
    required this.orderNumber,
    required this.kitchenName,
    required this.reason,
    required this.body,
    required this.resolved,
    required this.adminNote,
    required this.createdAt,
  });

  factory ProblemReport.fromJson(Map<String, dynamic> j) => ProblemReport(
    id: j['id'] as String,
    orderId: j['order_id'] as String?,
    orderNumber: (j['order_number'] as num?)?.toInt(),
    kitchenName: j['kitchen_name'] as String?,
    reason: ReportReason.fromDb(j['reason'] as String),
    body: (j['body'] as String?) ?? '',
    resolved: j['status'] == 'resolved',
    adminNote: (j['admin_note'] as String?) ?? '',
    createdAt: j['created_at'] == null
        ? DateTime.now()
        : DateTime.parse(j['created_at'] as String),
  );
}

class AdminOverview {
  final int pendingKitchens,
      approvedKitchens,
      ordersToday,
      openOrders,
      openReports,
      customers;
  const AdminOverview(
    this.pendingKitchens,
    this.approvedKitchens,
    this.ordersToday,
    this.openOrders,
    this.openReports,
    this.customers,
  );
}

class StatementRow {
  final String kitchenId, kitchenName, town;
  final int completedOrders,
      grossAgorot,
      feeAgorot,
      declined,
      cancelled,
      noShows;
  const StatementRow({
    required this.kitchenId,
    required this.kitchenName,
    required this.town,
    required this.completedOrders,
    required this.grossAgorot,
    required this.feeAgorot,
    required this.declined,
    required this.cancelled,
    required this.noShows,
  });

  factory StatementRow.fromJson(Map<String, dynamic> j) => StatementRow(
    kitchenId: j['kitchen_id'] as String,
    kitchenName: j['kitchen_name'] as String,
    town: j['town'] as String,
    completedOrders: (j['completed_orders'] as num).toInt(),
    grossAgorot: (j['gross_agorot'] as num).toInt(),
    feeAgorot: (j['fee_agorot'] as num).toInt(),
    declined: (j['declined'] as num).toInt(),
    cancelled: (j['cancelled'] as num).toInt(),
    noShows: (j['no_shows'] as num).toInt(),
  );
}

/// Kitchen as the admin sees it: with its private address for vetting.
class AdminKitchen {
  final Kitchen kitchen;
  final String? address;
  final int dishCount;
  const AdminKitchen(this.kitchen, this.address, this.dishCount);
}

class AdminRepository {
  final Backend _b;
  AdminRepository(this._b);

  /// Any signed-in party of an order can report a problem with it.
  Future<void> report(String orderId, ReportReason reason, String body) async {
    await _b.call('submitReport', {
      'order_id': orderId,
      'reason': reason.db,
      'body': body.trim(),
    });
  }

  Future<AdminOverview> overview() async {
    final r = await _b.call('adminOverview') as Map<String, dynamic>;
    int n(String k) => (r[k] as num).toInt();
    return AdminOverview(
      n('pending_kitchens'),
      n('approved_kitchens'),
      n('orders_today'),
      n('open_orders'),
      n('open_reports'),
      n('customers'),
    );
  }

  Future<List<AdminKitchen>> kitchens() async {
    final rows = await _b.call('adminKitchens') as List;
    return rows.map((e) {
      final r = e as Map<String, dynamic>;
      return AdminKitchen(
        Kitchen.fromJson(r['kitchen'] as Map<String, dynamic>),
        r['address'] as String?,
        (r['dish_count'] as num).toInt(),
      );
    }).toList();
  }

  Future<void> setKitchenStatus(String kitchenId, KitchenStatus status) async {
    await _b.call('adminSetKitchenStatus', {
      'kitchen_id': kitchenId,
      'status': status.name,
    });
  }

  /// Admins read reports straight from Firestore (the rules allow it).
  Future<List<ProblemReport>> reports({bool includeResolved = false}) async {
    var q = _b.db.collection('reports').orderBy('created_at', descending: true);
    if (!includeResolved) q = q.where('status', isEqualTo: 'open');
    final snap = await q.limit(200).get();
    return snap.docs.map((d) => ProblemReport.fromJson(docJson(d))).toList();
  }

  Future<void> resolve(String reportId, String note) async {
    await _b.call('adminResolveReport', {
      'report_id': reportId,
      'note': note.trim(),
    });
  }

  Future<List<StatementRow>> statement(DateTime month, {int feeBps = 0}) async {
    final rows = await _b.call('adminMonthlyStatement', {
      'month': dbDate(DateTime(month.year, month.month)),
      'fee_bps': feeBps,
    }) as List;
    return rows
        .map((r) => StatementRow.fromJson(r as Map<String, dynamic>))
        .toList();
  }
}
