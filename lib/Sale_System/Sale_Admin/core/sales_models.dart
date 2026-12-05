part of '../admin_sales_dashboard.dart';

// =========================================================
// DATA WRAPPERS (raw Firestore maps, so extra fields never break anything)
// =========================================================
class _Lead {
  _Lead(this.id, this.d);
  final String id;
  final Map<String, dynamic> d;
  String s(String k) => (d[k] ?? '').toString();
  double n(String k) => _num(d[k]);
  String get status => s('status').isEmpty ? LeadStatus.submitted : s('status');
  String get repUid => s('repUid');
  String get repId => s('repId');
  String get repName => s('repName');
  String get customer => s('customerName');
  String get phone => s('phone');
  String get email => s('email');
  String get address => s('address');
  String get service => s('service');
  String get desc => s('description');
  String get assigned => s('assignedToName');
  double get budgetMin => n('budgetMin');
  double get budgetMax => n('budgetMax');
  double get estimate => n('estimateAmount');
  double get contract => n('contractValue');
  double get paid => n('amountPaid');
  DateTime get created => _ts(d['createdAt']) ?? DateTime.now();
  DateTime get updated => _ts(d['updatedAt']) ?? created;
  DateTime get wonAt => _ts(d['wonAt']) ?? updated;
  List<String> get photos => List<String>.from(d['photos'] ?? const []);
  List<String> get keys => List<String>.from(d['dedupeKeys'] ?? const []);
  String get budget => budgetMax <= 0
      ? '—'
      : '${money(budgetMin, cents: false)} – ${money(budgetMax, cents: false)}';
}

class _Com {
  _Com(this.id, this.d);
  final String id;
  final Map<String, dynamic> d;
  String get repUid => (d['repUid'] ?? '').toString();
  String get customer => (d['customerName'] ?? '').toString();
  String get service => (d['service'] ?? '').toString();
  String get status => (d['status'] ?? 'pending').toString();
  String get method => (d['paymentMethod'] ?? '').toString();
  double get cv => _num(d['contractValue']);
  double get rate => _normRate(d['rate'], 0.10);
  double get total => _num(d['totalCommission']);
  double get rel => _num(d['releasableAmount']);
  double get paid => _num(d['paidAmount']);
  double get approvedAmount => _num(d['approvedAmount']);
  bool get approved => d['approved'] == true;
  bool get manualVoid => d['manualVoid'] == true;
  DateTime? get paidAt => _ts(d['paidAt']);
  DateTime get updated => _ts(d['updatedAt']) ?? DateTime.now();
  double get awaiting => math.max(0, total - rel);
  double get underReview => approved ? 0 : math.max(0, rel - paid);
  double get ready => approved ? math.max(0, rel - paid) : 0;
  double get outstanding => math.max(0, total - paid);
}

class _RepLite {
  _RepLite(this.uid, this.name, this.repId, this.rate, this.status);
  final String uid, name, repId, status;
  final double rate;
}
