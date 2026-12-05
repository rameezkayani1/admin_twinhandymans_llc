part of '../admin_sales_dashboard.dart';

// =========================================================
// STORE – live data + every write (batched so history/notifications
// can never get out of sync with the change itself)
// =========================================================
class _Store extends ChangeNotifier {
  final db = FirebaseFirestore.instance;
  List<_Lead> leads = [];
  List<_Com> coms = [];
  List<_RepLite> reps = [];
  List<Map<String, dynamic>> promos = [];
  List<String> estimators = [];
  double defaultRate = kDefaultCommissionRate / 100;
  String? error;
  int _loadedCount = 0;
  bool get loaded => _loadedCount >= 4;
  final _subs = <dynamic>[];

  String get adminName {
    final u = FirebaseAuth.instance.currentUser;
    return u?.displayName ?? u?.email ?? 'Admin';
  }

  void start() {
    void err(Object e) {
      error = '$e';
      notifyListeners();
    }

    void first() {
      _loadedCount++;
    }

    var l0 = false, c0 = false, r0 = false, p0 = false;
    _subs.addAll([
      db.collection('leads').snapshots().listen((q) {
        leads = q.docs.map((s) => _Lead(s.id, s.data())).toList()
          ..sort((a, b) => b.created.compareTo(a.created));
        if (!l0) {
          l0 = true;
          first();
        }
        notifyListeners();
      }, onError: err),
      db.collection('commissions').snapshots().listen((q) {
        coms = q.docs.map((s) => _Com(s.id, s.data())).toList()
          ..sort((a, b) => b.updated.compareTo(a.updated));
        if (!c0) {
          c0 = true;
          first();
        }
        notifyListeners();
      }, onError: err),
      db.collection('reps').snapshots().listen((q) {
        reps =
            q.docs.map((s) {
              final d = s.data();
              return _RepLite(
                s.id,
                (d['name'] ?? '').toString(),
                (d['repId'] ?? '').toString(),
                _normRate(d['commissionRate'], defaultRate),
                (d['status'] ?? 'pending').toString(),
              );
            }).toList()..sort(
              (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
            );
        if (!r0) {
          r0 = true;
          first();
        }
        notifyListeners();
      }, onError: err),
      db.collection('promos').snapshots().listen((q) {
        promos = q.docs.map((s) => {'id': s.id, ...s.data()}).toList()
          ..sort((a, b) {
            final x = _ts(a['createdAt']), y = _ts(b['createdAt']);
            if (x == null || y == null) return 0;
            return y.compareTo(x);
          });
        if (!p0) {
          p0 = true;
          first();
        }
        notifyListeners();
      }, onError: err),
      db.doc('settings/team').snapshots().listen((s) {
        estimators = List<String>.from(s.data()?['estimators'] ?? const []);
        notifyListeners();
      }, onError: (_) {}),
      db.doc('settings/commission').snapshots().listen((s) {
        defaultRate = _normRate(s.data()?['defaultRate'], defaultRate);
        notifyListeners();
      }, onError: (_) {}),
    ]);
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    super.dispose();
  }

  // ── lookups ───────────────────────────────────────────────────────────────
  _Lead? lead(String id) {
    for (final l in leads) {
      if (l.id == id) return l;
    }
    return null;
  }

  _Com? comOf(String leadId) {
    for (final c in coms) {
      if (c.id == leadId) return c;
    }
    return null;
  }

  double repRate(String uid) {
    for (final r in reps) {
      if (r.uid == uid) return r.rate;
    }
    return defaultRate;
  }

  String repLabel(String uid, String fallback) {
    for (final r in reps) {
      if (r.uid == uid) return r.name;
    }
    return fallback;
  }

  // ── building blocks ───────────────────────────────────────────────────────
  void _notify(
    WriteBatch b,
    String uid,
    String title,
    String body, {
    String type = 'lead',
    String leadId = '',
  }) {
    if (uid.isEmpty) return;
    b.set(db.collection('notifications').doc(), {
      'uid': uid,
      'title': title,
      'body': body,
      'type': type,
      'leadId': leadId,
      'read': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Map<String, dynamic> _calc({
    required double cv,
    required double customerPaid,
    required double rate,
    required double paid,
    required double approvedAmt,
    required bool voided,
  }) {
    final total = _r2(cv * rate);
    final rel = _r2(math.min(customerPaid, cv) * rate);
    final approved = rel > 0 && approvedAmt + 0.005 >= rel;
    String st;
    if (voided) {
      st = 'void';
    } else if (total > 0 && paid >= total - 0.005) {
      st = 'paid';
    } else if (paid > 0) {
      st = 'partially_paid';
    } else if (approved) {
      st = 'approved';
    } else if (rel > 0) {
      st = 'payable';
    } else {
      st = 'pending';
    }
    return {
      'contractValue': cv,
      'rate': rate,
      'totalCommission': total,
      'releasableAmount': rel,
      'approved': approved,
      'status': st,
    };
  }

  /// Creates / recalculates reps' commission from the lead's contract value
  /// and VERIFIED customer payments.
  void _syncCom(WriteBatch b, _Lead l, Map<String, dynamic> m) {
    final cv = _num(m['contractValue']);
    final st = (m['status'] ?? '').toString();
    final cur = comOf(l.id);
    final ref = db.collection('commissions').doc(l.id);
    if (LeadStatus.isClosed(st)) {
      if (cur != null && cur.paid <= 0 && cur.status != 'void') {
        b.update(ref, {
          'status': 'void',
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      return;
    }
    if (!LeadStatus.isWon(st) || cv <= 0) return;
    final calc = _calc(
      cv: cv,
      customerPaid: _num(m['amountPaid']),
      rate: cur?.rate ?? repRate(l.repUid),
      paid: cur?.paid ?? 0,
      approvedAmt: cur?.approvedAmount ?? 0,
      voided: cur?.manualVoid ?? false,
    );
    b.set(ref, {
      'repUid': l.repUid,
      'repId': l.repId,
      'leadId': l.id,
      'customerName': l.customer,
      'service': l.service,
      ...calc,
      'paidAmount': cur?.paid ?? 0,
      'updatedAt': FieldValue.serverTimestamp(),
      if (cur == null) 'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    final changed =
        cur == null ||
        (_num(calc['totalCommission']) - cur.total).abs() > 0.005 ||
        (_num(calc['releasableAmount']) - cur.rel).abs() > 0.005;
    if (changed) {
      b.set(ref.collection('history').doc(), {
        'action': cur == null ? 'created' : 'recalculated',
        'message': cur == null
            ? 'Commission created: ${money(_num(calc['totalCommission']))} at ${_pct(_num(calc['rate']))}'
            : 'Recalculated: total ${money(_num(calc['totalCommission']))}, released ${money(_num(calc['releasableAmount']))}',
        'by': adminName,
        'at': FieldValue.serverTimestamp(),
      });
    }
  }

  // ── leads ─────────────────────────────────────────────────────────────────
  Future<void> updateLead(
    _Lead l,
    Map<String, dynamic> ch, {
    required String action,
    required String message,
    String? notifyTitle,
    String? notifyBody,
  }) async {
    final b = db.batch();
    final ref = db.collection('leads').doc(l.id);
    final newStatus = (ch['status'] ?? l.status).toString();
    final extra = <String, dynamic>{};
    if (LeadStatus.isWon(newStatus) && !LeadStatus.isWon(l.status)) {
      extra['wonAt'] = FieldValue.serverTimestamp();
    }
    b.update(ref, {
      ...ch,
      ...extra,
      'updatedAt': FieldValue.serverTimestamp(),
      'lastUpdatedBy': adminName,
    });
    b.set(ref.collection('history').doc(), {
      'action': action,
      'message': message,
      'by': adminName,
      'at': FieldValue.serverTimestamp(),
    });
    if (notifyTitle != null) {
      _notify(b, l.repUid, notifyTitle, notifyBody ?? '', leadId: l.id);
    }
    _syncCom(b, l, {...l.d, ...ch});

    // release / re-take the duplicate-protection keys
    final wasClosed = LeadStatus.isClosed(l.status);
    final nowClosed = LeadStatus.isClosed(newStatus);
    if (nowClosed && !wasClosed) {
      for (final k in l.keys) {
        b.delete(db.collection('dedupe_keys').doc(k));
      }
    } else if (!nowClosed && wasClosed) {
      for (final k in l.keys) {
        b.set(db.collection('dedupe_keys').doc(k), {
          'leadId': l.id,
          'repUid': l.repUid,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
    }
    await b.commit();
  }

  Future<void> addNote(_Lead l, String note) async {
    await db.collection('leads').doc(l.id).collection('history').add({
      'action': 'note',
      'message': 'Note: $note',
      'by': adminName,
      'at': FieldValue.serverTimestamp(),
    });
  }

  // ── payments ──────────────────────────────────────────────────────────────
  Future<void> _recalcPaid(
    _Lead l,
    String message, {
    bool notify = false,
  }) async {
    final snap = await db
        .collection('leads')
        .doc(l.id)
        .collection('payments')
        .get();
    var sum = 0.0;
    for (final p in snap.docs) {
      if (p.data()['verified'] == true) sum += _num(p.data()['amount']);
    }
    await updateLead(
      l,
      {'amountPaid': _r2(sum)},
      action: 'payment',
      message: message,
      notifyTitle: notify ? 'Customer payment received' : null,
      notifyBody: notify
          ? '${l.customer}: payment verified. Your commission is updated.'
          : null,
    );
  }

  Future<void> addPayment(
    _Lead l,
    double amount,
    String method,
    DateTime date,
    String note,
    bool verified,
  ) async {
    await db.collection('leads').doc(l.id).collection('payments').add({
      'amount': amount,
      'method': method,
      'date': Timestamp.fromDate(date),
      'note': note,
      'verified': verified,
      'by': adminName,
      'createdAt': FieldValue.serverTimestamp(),
      if (verified) 'verifiedBy': adminName,
    });
    await _recalcPaid(
      l,
      'Customer payment ${money(amount)} recorded (${_payMethods[method] ?? method})'
      '${verified ? ' and verified' : ' – awaiting verification'}',
      notify: verified,
    );
  }

  Future<void> setPaymentVerified(
    _Lead l,
    String pid,
    double amount,
    bool v,
  ) async {
    await db
        .collection('leads')
        .doc(l.id)
        .collection('payments')
        .doc(pid)
        .update({'verified': v, if (v) 'verifiedBy': adminName});
    await _recalcPaid(
      l,
      'Payment ${money(amount)} ${v ? 'verified' : 'marked unverified'}',
      notify: v,
    );
  }

  // ── commissions ───────────────────────────────────────────────────────────
  void _comHistory(WriteBatch b, _Com c, String action, String message) {
    b.set(db.collection('commissions').doc(c.id).collection('history').doc(), {
      'action': action,
      'message': message,
      'by': adminName,
      'at': FieldValue.serverTimestamp(),
    });
  }

  Future<void> approveCom(_Com c) async {
    final b = db.batch();
    final ref = db.collection('commissions').doc(c.id);
    final calc = _calc(
      cv: c.cv,
      customerPaid: c.rate == 0 ? 0 : c.rel / c.rate,
      rate: c.rate,
      paid: c.paid,
      approvedAmt: c.rel,
      voided: false,
    );
    b.update(ref, {
      ...calc,
      'approvedAmount': c.rel,
      'approvedAt': FieldValue.serverTimestamp(),
      'approvedBy': adminName,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    _comHistory(b, c, 'approved', 'Approved ${money(c.rel)} for payout');
    _notify(
      b,
      c.repUid,
      'Commission approved',
      '${c.customer}: ${money(c.rel - c.paid)} approved and will be paid out.',
      type: 'commission',
      leadId: c.id,
    );
    await b.commit();
  }

  Future<void> payCom(
    _Com c,
    double amount,
    DateTime date,
    String method,
    String ref,
  ) async {
    final b = db.batch();
    final newPaid = _r2(c.paid + amount);
    final calc = _calc(
      cv: c.cv,
      customerPaid: c.rate == 0 ? 0 : c.rel / c.rate,
      rate: c.rate,
      paid: newPaid,
      approvedAmt: c.approvedAmount,
      voided: false,
    );
    b.update(db.collection('commissions').doc(c.id), {
      ...calc,
      'paidAmount': newPaid,
      'paidAt': Timestamp.fromDate(date),
      'paymentMethod': _payMethods[method] ?? method,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    _comHistory(
      b,
      c,
      'paid',
      'Paid ${money(amount)} on ${fmtDate(date)} via ${_payMethods[method] ?? method}${ref.isEmpty ? '' : ' (ref: $ref)'}',
    );
    _notify(
      b,
      c.repUid,
      'Commission paid',
      '${money(amount)} for ${c.customer} was paid via ${_payMethods[method] ?? method} on ${fmtDate(date)}.',
      type: 'commission',
      leadId: c.id,
    );
    await b.commit();
  }

  Future<void> setComRate(_Com c, double rate, String reason) async {
    final b = db.batch();
    final calc = _calc(
      cv: c.cv,
      customerPaid: rate == 0 && c.rate == 0
          ? 0
          : (c.rate == 0 ? 0 : c.rel / c.rate),
      rate: rate,
      paid: c.paid,
      approvedAmt: c.approvedAmount,
      voided: c.manualVoid,
    );
    b.update(db.collection('commissions').doc(c.id), {
      ...calc,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    _comHistory(
      b,
      c,
      'rate_changed',
      'Rate ${_pct(c.rate)} → ${_pct(rate)}${reason.isEmpty ? '' : '. $reason'}',
    );
    _notify(
      b,
      c.repUid,
      'Commission adjusted',
      '${c.customer}: rate is now ${_pct(rate)}.',
      type: 'commission',
      leadId: c.id,
    );
    await b.commit();
  }

  Future<void> voidCom(_Com c, bool voided, String reason) async {
    final b = db.batch();
    b.update(db.collection('commissions').doc(c.id), {
      'manualVoid': voided,
      'status': voided ? 'void' : (c.rel > 0 ? 'payable' : 'pending'),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    _comHistory(
      b,
      c,
      voided ? 'voided' : 'restored',
      '${voided ? 'Voided' : 'Restored'}${reason.isEmpty ? '' : ': $reason'}',
    );
    await b.commit();
  }

  // ── settings / promos ─────────────────────────────────────────────────────
  Future<void> saveDefaultRate(double fraction) => db
      .doc('settings/commission')
      .set({'defaultRate': fraction}, SetOptions(merge: true));

  Future<void> saveEstimators(List<String> list) => db.doc('settings/team').set(
    {'estimators': list},
    SetOptions(merge: true),
  );

  Future<void> createPromo(String title, String body, bool notifyReps) async {
    await db.collection('promos').add({
      'title': title,
      'body': body,
      'active': true,
      'createdAt': FieldValue.serverTimestamp(),
      'createdBy': adminName,
    });
    if (!notifyReps) return;
    final approved = reps.where((r) => r.status == 'approved').toList();
    for (var i = 0; i < approved.length; i += 400) {
      final b = db.batch();
      for (final r in approved.skip(i).take(400)) {
        _notify(b, r.uid, title, body, type: 'promo');
      }
      await b.commit();
    }
  }
}
