import 'package:supabase_flutter/supabase_flutter.dart';

import 'models.dart';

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
    orderNumber: ((j['orders'] as Map<String, dynamic>?)?['number'] as num?)
        ?.toInt(),
    kitchenName: (j['kitchens'] as Map<String, dynamic>?)?['name'] as String?,
    reason: ReportReason.fromDb(j['reason'] as String),
    body: (j['body'] as String?) ?? '',
    resolved: j['status'] == 'resolved',
    adminNote: (j['admin_note'] as String?) ?? '',
    createdAt: DateTime.parse(j['created_at'] as String),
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
  final SupabaseClient _db;
  AdminRepository(this._db);

  /// Any signed-in party of an order can report a problem with it.
  Future<void> report(String orderId, ReportReason reason, String body) async {
    await _db.rpc(
      'submit_report',
      params: {
        'p_order_id': orderId,
        'p_reason': reason.db,
        'p_body': body.trim(),
      },
    );
  }

  Future<AdminOverview> overview() async {
    final rows = await _db.rpc('admin_overview') as List;
    final r = rows.first as Map<String, dynamic>;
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
    final rows = await _db
        .from('kitchens')
        .select('*, kitchen_private(address), dishes(count)')
        .order('created_at', ascending: false);
    return rows.map((r) {
      final priv = r['kitchen_private'];
      final address = priv is Map
          ? priv['address'] as String?
          : (priv is List && priv.isNotEmpty
                ? priv.first['address'] as String?
                : null);
      final dishes = r['dishes'];
      final count = dishes is List && dishes.isNotEmpty
          ? (dishes.first['count'] as num).toInt()
          : 0;
      return AdminKitchen(Kitchen.fromJson(r), address, count);
    }).toList();
  }

  Future<void> setKitchenStatus(String kitchenId, KitchenStatus status) async {
    await _db.rpc(
      'admin_set_kitchen_status',
      params: {'p_kitchen_id': kitchenId, 'p_status': status.name},
    );
  }

  Future<List<ProblemReport>> reports({bool includeResolved = false}) async {
    var q = _db.from('reports').select('*, orders(number), kitchens(name)');
    if (!includeResolved) q = q.eq('status', 'open');
    final rows = await q.order('created_at', ascending: false).limit(200);
    return rows.map(ProblemReport.fromJson).toList();
  }

  Future<void> resolve(String reportId, String note) async {
    await _db.rpc(
      'admin_resolve_report',
      params: {'p_report_id': reportId, 'p_note': note.trim()},
    );
  }

  Future<List<StatementRow>> statement(DateTime month, {int feeBps = 0}) async {
    final rows = await _db.rpc(
      'admin_monthly_statement',
      params: {
        'p_month': dbDate(DateTime(month.year, month.month)),
        'p_fee_bps': feeBps,
      },
    ) as List;
    return rows
        .map((r) => StatementRow.fromJson(r as Map<String, dynamic>))
        .toList();
  }
}
