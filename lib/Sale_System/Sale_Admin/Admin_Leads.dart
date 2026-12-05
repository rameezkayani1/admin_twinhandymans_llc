// // Save as: lib/Admin/pages/sales/admin_sales_dashboard.dart
// //
// // Admin Dashboard for the Sales Representative system (split into files).
// //  • Overview        – screens/overview_page.dart
// //  • Leads           – screens/leads_page.dart + screens/lead_detail.dart
// //  • Commissions     – screens/commissions_page.dart
// //  • Representatives – embeds your RepManagementPage (approve/reject/rates)
// //  • Reports         – screens/reports_page.dart
// //  • Promos & settings – screens/settings_page.dart
// //
// // All files below are `part` files of this library, so the private (_Name)
// // classes keep working exactly as before – no renaming needed.
// //
// // pubspec.yaml:   file_saver: ^0.2.14
// // Usage:          Get.to(() => const AdminSalesDashboard());
// import 'dart:convert';
// import 'dart:math' as math;
// import 'dart:typed_data';

// import 'package:admin_twinhandymans_llc/Sale_System/Sale_Portal/Sale_model.dart';
// import 'package:admin_twinhandymans_llc/Sale_System/admin_approval.dart'
//     show kDefaultCommissionRate, RepManagementPage;
// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:file_saver/file_saver.dart';
// import 'package:firebase_auth/firebase_auth.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';

// // =========================================================
// // ROOT
// // =========================================================
// const _sections = <(IconData, String)>[
//   (Icons.space_dashboard_outlined, 'Overview'),
//   (Icons.assignment_outlined, 'Leads'),
//   (Icons.payments_outlined, 'Commissions'),
//   (Icons.groups_2_outlined, 'Representatives'),
//   (Icons.bar_chart_rounded, 'Reports'),
//   (Icons.tune_rounded, 'Promos & settings'),
// ];

// class AdminSalesDashboard extends StatefulWidget {
//   const AdminSalesDashboard({super.key});
//   @override
//   State<AdminSalesDashboard> createState() => _AdminSalesDashboardState();
// }

// class _AdminSalesDashboardState extends State<AdminSalesDashboard> {
//   final _store = _Store();
//   int _sec = 0;
//   late final Future<bool> _isAdmin = _checkAdmin();

//   @override
//   void initState() {
//     super.initState();
//     _store.start();
//   }

//   @override
//   void dispose() {
//     _store.dispose();
//     super.dispose();
//   }

//   Future<bool> _checkAdmin() async {
//     final u = FirebaseAuth.instance.currentUser;
//     if (u == null) return false;
//     final s = await FirebaseFirestore.instance
//         .collection('users')
//         .doc(u.uid)
//         .get();
//     final role = ((s.data()?['role'] as String?) ?? '').toLowerCase();
//     return role == 'admin' || role == 'owner';
//   }

//   void _go(int i) => setState(() => _sec = i);

//   Widget _page() {
//     switch (_sec) {
//       case 1:
//         return _LeadsPage(_store);
//       case 2:
//         return _CommissionsPage(_store);
//       case 4:
//         return _ReportsPage(_store);
//       case 5:
//         return _SettingsPage(_store);
//       default:
//         return _OverviewPage(_store, _go);
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     return FutureBuilder<bool>(
//       future: _isAdmin,
//       builder: (context, snap) {
//         if (snap.connectionState != ConnectionState.done) {
//           return const Scaffold(
//             backgroundColor: _bg,
//             body: Center(child: CircularProgressIndicator()),
//           );
//         }
//         if (snap.data != true) {
//           return const Scaffold(
//             backgroundColor: _bg,
//             body: _Empty(
//               Icons.lock_outline,
//               'No access. Only the owner or an admin can open this dashboard.',
//             ),
//           );
//         }
//         final w = MediaQuery.of(context).size.width;
//         final wide = w >= 1000;
//         return Scaffold(
//           backgroundColor: _bg,
//           drawer: wide
//               ? null
//               : Drawer(
//                   backgroundColor: _bgMid,
//                   child: SafeArea(
//                     child: _Sidebar(_sec, (i) {
//                       Navigator.of(context).pop();
//                       _go(i);
//                     }, _store),
//                   ),
//                 ),
//           appBar: AppBar(
//             backgroundColor: _bgMid,
//             foregroundColor: Colors.white,
//             elevation: 0,
//             automaticallyImplyLeading: !wide,
//             title: Text(
//               _sections[_sec].$2,
//               style: const TextStyle(fontWeight: FontWeight.w800),
//             ),
//           ),
//           body: Container(
//             decoration: const BoxDecoration(
//               gradient: LinearGradient(
//                 begin: Alignment.topLeft,
//                 end: Alignment.bottomRight,
//                 colors: [_bg, _bgMid, _bgEnd],
//               ),
//             ),
//             child: Row(
//               children: [
//                 if (wide)
//                   SizedBox(width: 250, child: _Sidebar(_sec, _go, _store)),
//                 Expanded(
//                   child: ListenableBuilder(
//                     listenable: _store,
//                     builder: (context, _) {
//                       if (_store.error != null) {
//                         return _Empty(
//                           Icons.error_outline,
//                           'Could not load data:\n${_store.error}',
//                         );
//                       }
//                       if (!_store.loaded) {
//                         return const Center(child: CircularProgressIndicator());
//                       }
//                       if (_sec == 3) {
//                         // The rep page manages its own scrolling / split view.
//                         return const RepManagementPage(embedded: true);
//                       }
//                       return SingleChildScrollView(
//                         key: ValueKey(_sec),
//                         padding: EdgeInsets.all(w < 600 ? 12 : 24),
//                         child: Center(
//                           child: ConstrainedBox(
//                             constraints: const BoxConstraints(maxWidth: 1240),
//                             child: _page(),
//                           ),
//                         ),
//                       );
//                     },
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         );
//       },
//     );
//   }
// }

// // // Save as: lib/Admin/pages/sales/admin_sales_dashboard.dart
// // //
// // // ONE-FILE Admin Dashboard for the Sales Representative system.
// // //  • Overview  – KPIs, needs-attention queue, pipeline, trends, top reps
// // //  • Leads     – search/filter, detail with status, assignment, estimate,
// // //                contract value, customer payments (verify), notes, history
// // //  • Commissions – approve, mark paid (date + method), adjust rate, void, history
// // //  • Representatives – embeds your RepManagementPage (approve/reject/rates)
// // //  • Reports   – monthly / annual, by rep, by service, CSV export (opens in Excel)
// // //  • Promos & settings – default rate, estimators / PMs, promos + notifications
// // //
// // // Responsive: >= 1000px sidebar layout, below that a drawer; every page
// // // reflows (tables become cards, columns stack) for tablet and phone.
// // //
// // // pubspec.yaml:   file_saver: ^0.2.14
// // // Usage:          Get.to(() => const AdminSalesDashboard());
// // import 'dart:convert';
// // import 'dart:math' as math;
// // import 'dart:typed_data';

// // import 'package:admin_twinhandymans_llc/Sale_System/Sale_Portal/Sale_model.dart';
// // import 'package:admin_twinhandymans_llc/Sale_System/admin_approval.dart'
// //     show kDefaultCommissionRate, RepManagementPage;
// // import 'package:cloud_firestore/cloud_firestore.dart';
// // import 'package:file_saver/file_saver.dart';
// // import 'package:firebase_auth/firebase_auth.dart';
// // import 'package:flutter/material.dart';
// // import 'package:flutter/services.dart';

// // // ── Tokens ──────────────────────────────────────────────────────────────────
// // const _bg = Color(0xFF070F24);
// // const _bgMid = Color(0xFF0E1F46);
// // const _bgEnd = Color(0xFF1B1646);
// // const _accent = Color(0xFF4F8CFF);
// // const _accent2 = Color(0xFF7C5CFF);
// // const _green = Color(0xFF34D399);
// // const _amber = Color(0xFFFFC857);
// // const _red = Color(0xFFFF6B6B);
// // const _orange = Color(0xFFFFA24D);
// // const _cyan = Color(0xFF22D3EE);
// // const _white = TextStyle(color: Colors.white);

// // const _payMethods = {
// //   'cash': 'Cash',
// //   'check': 'Check',
// //   'zelle': 'Zelle',
// //   'bank_transfer': 'Bank transfer',
// //   'card': 'Card',
// //   'cash_app': 'Cash App',
// //   'other': 'Other',
// // };

// // // =========================================================
// // // SMALL HELPERS
// // // =========================================================
// // double _num(dynamic v) => v is num ? v.toDouble() : 0;
// // double _r2(double v) => (v * 100).roundToDouble() / 100;
// // DateTime? _ts(dynamic v) => v is Timestamp ? v.toDate() : null;
// // String _iso(DateTime d) =>
// //     '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
// // String _pct(double rate) {
// //   final p = rate * 100;
// //   return '${p == p.roundToDouble() ? p.toStringAsFixed(0) : p.toStringAsFixed(1)}%';
// // }

// // /// Rates are stored as a fraction (0.10). Older data may hold 10 → normalise.
// // double _normRate(dynamic v, double fallback) {
// //   if (v is! num) return fallback;
// //   final d = v.toDouble();
// //   return d > 1 ? d / 100 : d;
// // }

// // void _toast(BuildContext c, String m, {bool error = false}) {
// //   if (!c.mounted) return;
// //   ScaffoldMessenger.of(c).showSnackBar(
// //     SnackBar(
// //       content: Text(m),
// //       behavior: SnackBarBehavior.floating,
// //       backgroundColor: error
// //           ? const Color(0xFFB3261E)
// //           : const Color(0xFF1F7A5A),
// //     ),
// //   );
// // }

// // String _csv(List<List<dynamic>> rows) => rows
// //     .map(
// //       (r) => r
// //           .map((c) {
// //             final s = (c ?? '').toString();
// //             return (s.contains(',') || s.contains('"') || s.contains('\n'))
// //                 ? '"${s.replaceAll('"', '""')}"'
// //                 : s;
// //           })
// //           .join(','),
// //     )
// //     .join('\r\n');

// // Future<void> _export(
// //   BuildContext c,
// //   String name,
// //   List<List<dynamic>> rows,
// // ) async {
// //   final text = '\uFEFF${_csv(rows)}'; // BOM → Excel reads UTF-8 correctly
// //   try {
// //     await FileSaver.instance.saveFile(
// //       name: name,
// //       bytes: Uint8List.fromList(utf8.encode(text)),
// //       // name: 'csv',
// //       mimeType: MimeType.csv,
// //     );
// //     _toast(c, 'Exported $name.csv');
// //   } catch (_) {
// //     await Clipboard.setData(ClipboardData(text: text));
// //     _toast(c, 'Download not available here – CSV copied to clipboard');
// //   }
// // }

// // Color _comColor(String s) {
// //   switch (s) {
// //     case 'paid':
// //       return _green;
// //     case 'approved':
// //     case 'partially_paid':
// //       return _cyan;
// //     case 'payable':
// //       return _amber;
// //     case 'void':
// //       return _red;
// //     default:
// //       return const Color(0xFF9DB2D6);
// //   }
// // }

// // String _comLabel(String s) =>
// //     const {
// //       'pending': 'Awaiting customer payment',
// //       'payable': 'Needs approval',
// //       'approved': 'Approved',
// //       'partially_paid': 'Partially paid',
// //       'paid': 'Paid',
// //       'void': 'Void',
// //     }[s] ??
// //     s;

// // // =========================================================
// // // DATA WRAPPERS (raw Firestore maps, so extra fields never break anything)
// // // =========================================================
// // class _Lead {
// //   _Lead(this.id, this.d);
// //   final String id;
// //   final Map<String, dynamic> d;
// //   String s(String k) => (d[k] ?? '').toString();
// //   double n(String k) => _num(d[k]);
// //   String get status => s('status').isEmpty ? LeadStatus.submitted : s('status');
// //   String get repUid => s('repUid');
// //   String get repId => s('repId');
// //   String get repName => s('repName');
// //   String get customer => s('customerName');
// //   String get phone => s('phone');
// //   String get email => s('email');
// //   String get address => s('address');
// //   String get service => s('service');
// //   String get desc => s('description');
// //   String get assigned => s('assignedToName');
// //   double get budgetMin => n('budgetMin');
// //   double get budgetMax => n('budgetMax');
// //   double get estimate => n('estimateAmount');
// //   double get contract => n('contractValue');
// //   double get paid => n('amountPaid');
// //   DateTime get created => _ts(d['createdAt']) ?? DateTime.now();
// //   DateTime get updated => _ts(d['updatedAt']) ?? created;
// //   DateTime get wonAt => _ts(d['wonAt']) ?? updated;
// //   List<String> get photos => List<String>.from(d['photos'] ?? const []);
// //   List<String> get keys => List<String>.from(d['dedupeKeys'] ?? const []);
// //   String get budget => budgetMax <= 0
// //       ? '—'
// //       : '${money(budgetMin, cents: false)} – ${money(budgetMax, cents: false)}';
// // }

// // class _Com {
// //   _Com(this.id, this.d);
// //   final String id;
// //   final Map<String, dynamic> d;
// //   String get repUid => (d['repUid'] ?? '').toString();
// //   String get customer => (d['customerName'] ?? '').toString();
// //   String get service => (d['service'] ?? '').toString();
// //   String get status => (d['status'] ?? 'pending').toString();
// //   String get method => (d['paymentMethod'] ?? '').toString();
// //   double get cv => _num(d['contractValue']);
// //   double get rate => _normRate(d['rate'], 0.10);
// //   double get total => _num(d['totalCommission']);
// //   double get rel => _num(d['releasableAmount']);
// //   double get paid => _num(d['paidAmount']);
// //   double get approvedAmount => _num(d['approvedAmount']);
// //   bool get approved => d['approved'] == true;
// //   bool get manualVoid => d['manualVoid'] == true;
// //   DateTime? get paidAt => _ts(d['paidAt']);
// //   DateTime get updated => _ts(d['updatedAt']) ?? DateTime.now();
// //   double get awaiting => math.max(0, total - rel);
// //   double get underReview => approved ? 0 : math.max(0, rel - paid);
// //   double get ready => approved ? math.max(0, rel - paid) : 0;
// //   double get outstanding => math.max(0, total - paid);
// // }

// // class _RepLite {
// //   _RepLite(this.uid, this.name, this.repId, this.rate, this.status);
// //   final String uid, name, repId, status;
// //   final double rate;
// // }

// // // =========================================================
// // // STORE – live data + every write (batched so history/notifications
// // // can never get out of sync with the change itself)
// // // =========================================================
// // class _Store extends ChangeNotifier {
// //   final db = FirebaseFirestore.instance;
// //   List<_Lead> leads = [];
// //   List<_Com> coms = [];
// //   List<_RepLite> reps = [];
// //   List<Map<String, dynamic>> promos = [];
// //   List<String> estimators = [];
// //   double defaultRate = kDefaultCommissionRate / 100;
// //   String? error;
// //   int _loadedCount = 0;
// //   bool get loaded => _loadedCount >= 4;
// //   final _subs = <dynamic>[];

// //   String get adminName {
// //     final u = FirebaseAuth.instance.currentUser;
// //     return u?.displayName ?? u?.email ?? 'Admin';
// //   }

// //   void start() {
// //     void err(Object e) {
// //       error = '$e';
// //       notifyListeners();
// //     }

// //     void first() {
// //       _loadedCount++;
// //     }

// //     var l0 = false, c0 = false, r0 = false, p0 = false;
// //     _subs.addAll([
// //       db.collection('leads').snapshots().listen((q) {
// //         leads = q.docs.map((s) => _Lead(s.id, s.data())).toList()
// //           ..sort((a, b) => b.created.compareTo(a.created));
// //         if (!l0) {
// //           l0 = true;
// //           first();
// //         }
// //         notifyListeners();
// //       }, onError: err),
// //       db.collection('commissions').snapshots().listen((q) {
// //         coms = q.docs.map((s) => _Com(s.id, s.data())).toList()
// //           ..sort((a, b) => b.updated.compareTo(a.updated));
// //         if (!c0) {
// //           c0 = true;
// //           first();
// //         }
// //         notifyListeners();
// //       }, onError: err),
// //       db.collection('reps').snapshots().listen((q) {
// //         reps =
// //             q.docs.map((s) {
// //               final d = s.data();
// //               return _RepLite(
// //                 s.id,
// //                 (d['name'] ?? '').toString(),
// //                 (d['repId'] ?? '').toString(),
// //                 _normRate(d['commissionRate'], defaultRate),
// //                 (d['status'] ?? 'pending').toString(),
// //               );
// //             }).toList()..sort(
// //               (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
// //             );
// //         if (!r0) {
// //           r0 = true;
// //           first();
// //         }
// //         notifyListeners();
// //       }, onError: err),
// //       db.collection('promos').snapshots().listen((q) {
// //         promos = q.docs.map((s) => {'id': s.id, ...s.data()}).toList()
// //           ..sort((a, b) {
// //             final x = _ts(a['createdAt']), y = _ts(b['createdAt']);
// //             if (x == null || y == null) return 0;
// //             return y.compareTo(x);
// //           });
// //         if (!p0) {
// //           p0 = true;
// //           first();
// //         }
// //         notifyListeners();
// //       }, onError: err),
// //       db.doc('settings/team').snapshots().listen((s) {
// //         estimators = List<String>.from(s.data()?['estimators'] ?? const []);
// //         notifyListeners();
// //       }, onError: (_) {}),
// //       db.doc('settings/commission').snapshots().listen((s) {
// //         defaultRate = _normRate(s.data()?['defaultRate'], defaultRate);
// //         notifyListeners();
// //       }, onError: (_) {}),
// //     ]);
// //   }

// //   @override
// //   void dispose() {
// //     for (final s in _subs) {
// //       s.cancel();
// //     }
// //     super.dispose();
// //   }

// //   // ── lookups ───────────────────────────────────────────────────────────────
// //   _Lead? lead(String id) {
// //     for (final l in leads) {
// //       if (l.id == id) return l;
// //     }
// //     return null;
// //   }

// //   _Com? comOf(String leadId) {
// //     for (final c in coms) {
// //       if (c.id == leadId) return c;
// //     }
// //     return null;
// //   }

// //   double repRate(String uid) {
// //     for (final r in reps) {
// //       if (r.uid == uid) return r.rate;
// //     }
// //     return defaultRate;
// //   }

// //   String repLabel(String uid, String fallback) {
// //     for (final r in reps) {
// //       if (r.uid == uid) return r.name;
// //     }
// //     return fallback;
// //   }

// //   // ── building blocks ───────────────────────────────────────────────────────
// //   void _notify(
// //     WriteBatch b,
// //     String uid,
// //     String title,
// //     String body, {
// //     String type = 'lead',
// //     String leadId = '',
// //   }) {
// //     if (uid.isEmpty) return;
// //     b.set(db.collection('notifications').doc(), {
// //       'uid': uid,
// //       'title': title,
// //       'body': body,
// //       'type': type,
// //       'leadId': leadId,
// //       'read': false,
// //       'createdAt': FieldValue.serverTimestamp(),
// //     });
// //   }

// //   Map<String, dynamic> _calc({
// //     required double cv,
// //     required double customerPaid,
// //     required double rate,
// //     required double paid,
// //     required double approvedAmt,
// //     required bool voided,
// //   }) {
// //     final total = _r2(cv * rate);
// //     final rel = _r2(math.min(customerPaid, cv) * rate);
// //     final approved = rel > 0 && approvedAmt + 0.005 >= rel;
// //     String st;
// //     if (voided) {
// //       st = 'void';
// //     } else if (total > 0 && paid >= total - 0.005) {
// //       st = 'paid';
// //     } else if (paid > 0) {
// //       st = 'partially_paid';
// //     } else if (approved) {
// //       st = 'approved';
// //     } else if (rel > 0) {
// //       st = 'payable';
// //     } else {
// //       st = 'pending';
// //     }
// //     return {
// //       'contractValue': cv,
// //       'rate': rate,
// //       'totalCommission': total,
// //       'releasableAmount': rel,
// //       'approved': approved,
// //       'status': st,
// //     };
// //   }

// //   /// Creates / recalculates reps' commission from the lead's contract value
// //   /// and VERIFIED customer payments.
// //   void _syncCom(WriteBatch b, _Lead l, Map<String, dynamic> m) {
// //     final cv = _num(m['contractValue']);
// //     final st = (m['status'] ?? '').toString();
// //     final cur = comOf(l.id);
// //     final ref = db.collection('commissions').doc(l.id);
// //     if (LeadStatus.isClosed(st)) {
// //       if (cur != null && cur.paid <= 0 && cur.status != 'void') {
// //         b.update(ref, {
// //           'status': 'void',
// //           'updatedAt': FieldValue.serverTimestamp(),
// //         });
// //       }
// //       return;
// //     }
// //     if (!LeadStatus.isWon(st) || cv <= 0) return;
// //     final calc = _calc(
// //       cv: cv,
// //       customerPaid: _num(m['amountPaid']),
// //       rate: cur?.rate ?? repRate(l.repUid),
// //       paid: cur?.paid ?? 0,
// //       approvedAmt: cur?.approvedAmount ?? 0,
// //       voided: cur?.manualVoid ?? false,
// //     );
// //     b.set(ref, {
// //       'repUid': l.repUid,
// //       'repId': l.repId,
// //       'leadId': l.id,
// //       'customerName': l.customer,
// //       'service': l.service,
// //       ...calc,
// //       'paidAmount': cur?.paid ?? 0,
// //       'updatedAt': FieldValue.serverTimestamp(),
// //       if (cur == null) 'createdAt': FieldValue.serverTimestamp(),
// //     }, SetOptions(merge: true));
// //     final changed =
// //         cur == null ||
// //         (_num(calc['totalCommission']) - cur.total).abs() > 0.005 ||
// //         (_num(calc['releasableAmount']) - cur.rel).abs() > 0.005;
// //     if (changed) {
// //       b.set(ref.collection('history').doc(), {
// //         'action': cur == null ? 'created' : 'recalculated',
// //         'message': cur == null
// //             ? 'Commission created: ${money(_num(calc['totalCommission']))} at ${_pct(_num(calc['rate']))}'
// //             : 'Recalculated: total ${money(_num(calc['totalCommission']))}, released ${money(_num(calc['releasableAmount']))}',
// //         'by': adminName,
// //         'at': FieldValue.serverTimestamp(),
// //       });
// //     }
// //   }

// //   // ── leads ─────────────────────────────────────────────────────────────────
// //   Future<void> updateLead(
// //     _Lead l,
// //     Map<String, dynamic> ch, {
// //     required String action,
// //     required String message,
// //     String? notifyTitle,
// //     String? notifyBody,
// //   }) async {
// //     final b = db.batch();
// //     final ref = db.collection('leads').doc(l.id);
// //     final newStatus = (ch['status'] ?? l.status).toString();
// //     final extra = <String, dynamic>{};
// //     if (LeadStatus.isWon(newStatus) && !LeadStatus.isWon(l.status)) {
// //       extra['wonAt'] = FieldValue.serverTimestamp();
// //     }
// //     b.update(ref, {
// //       ...ch,
// //       ...extra,
// //       'updatedAt': FieldValue.serverTimestamp(),
// //       'lastUpdatedBy': adminName,
// //     });
// //     b.set(ref.collection('history').doc(), {
// //       'action': action,
// //       'message': message,
// //       'by': adminName,
// //       'at': FieldValue.serverTimestamp(),
// //     });
// //     if (notifyTitle != null) {
// //       _notify(b, l.repUid, notifyTitle, notifyBody ?? '', leadId: l.id);
// //     }
// //     _syncCom(b, l, {...l.d, ...ch});

// //     // release / re-take the duplicate-protection keys
// //     final wasClosed = LeadStatus.isClosed(l.status);
// //     final nowClosed = LeadStatus.isClosed(newStatus);
// //     if (nowClosed && !wasClosed) {
// //       for (final k in l.keys) {
// //         b.delete(db.collection('dedupe_keys').doc(k));
// //       }
// //     } else if (!nowClosed && wasClosed) {
// //       for (final k in l.keys) {
// //         b.set(db.collection('dedupe_keys').doc(k), {
// //           'leadId': l.id,
// //           'repUid': l.repUid,
// //           'createdAt': FieldValue.serverTimestamp(),
// //         });
// //       }
// //     }
// //     await b.commit();
// //   }

// //   Future<void> addNote(_Lead l, String note) async {
// //     await db.collection('leads').doc(l.id).collection('history').add({
// //       'action': 'note',
// //       'message': 'Note: $note',
// //       'by': adminName,
// //       'at': FieldValue.serverTimestamp(),
// //     });
// //   }

// //   // ── payments ──────────────────────────────────────────────────────────────
// //   Future<void> _recalcPaid(
// //     _Lead l,
// //     String message, {
// //     bool notify = false,
// //   }) async {
// //     final snap = await db
// //         .collection('leads')
// //         .doc(l.id)
// //         .collection('payments')
// //         .get();
// //     var sum = 0.0;
// //     for (final p in snap.docs) {
// //       if (p.data()['verified'] == true) sum += _num(p.data()['amount']);
// //     }
// //     await updateLead(
// //       l,
// //       {'amountPaid': _r2(sum)},
// //       action: 'payment',
// //       message: message,
// //       notifyTitle: notify ? 'Customer payment received' : null,
// //       notifyBody: notify
// //           ? '${l.customer}: payment verified. Your commission is updated.'
// //           : null,
// //     );
// //   }

// //   Future<void> addPayment(
// //     _Lead l,
// //     double amount,
// //     String method,
// //     DateTime date,
// //     String note,
// //     bool verified,
// //   ) async {
// //     await db.collection('leads').doc(l.id).collection('payments').add({
// //       'amount': amount,
// //       'method': method,
// //       'date': Timestamp.fromDate(date),
// //       'note': note,
// //       'verified': verified,
// //       'by': adminName,
// //       'createdAt': FieldValue.serverTimestamp(),
// //       if (verified) 'verifiedBy': adminName,
// //     });
// //     await _recalcPaid(
// //       l,
// //       'Customer payment ${money(amount)} recorded (${_payMethods[method] ?? method})'
// //       '${verified ? ' and verified' : ' – awaiting verification'}',
// //       notify: verified,
// //     );
// //   }

// //   Future<void> setPaymentVerified(
// //     _Lead l,
// //     String pid,
// //     double amount,
// //     bool v,
// //   ) async {
// //     await db
// //         .collection('leads')
// //         .doc(l.id)
// //         .collection('payments')
// //         .doc(pid)
// //         .update({'verified': v, if (v) 'verifiedBy': adminName});
// //     await _recalcPaid(
// //       l,
// //       'Payment ${money(amount)} ${v ? 'verified' : 'marked unverified'}',
// //       notify: v,
// //     );
// //   }

// //   // ── commissions ───────────────────────────────────────────────────────────
// //   void _comHistory(WriteBatch b, _Com c, String action, String message) {
// //     b.set(db.collection('commissions').doc(c.id).collection('history').doc(), {
// //       'action': action,
// //       'message': message,
// //       'by': adminName,
// //       'at': FieldValue.serverTimestamp(),
// //     });
// //   }

// //   Future<void> approveCom(_Com c) async {
// //     final b = db.batch();
// //     final ref = db.collection('commissions').doc(c.id);
// //     final calc = _calc(
// //       cv: c.cv,
// //       customerPaid: c.rate == 0 ? 0 : c.rel / c.rate,
// //       rate: c.rate,
// //       paid: c.paid,
// //       approvedAmt: c.rel,
// //       voided: false,
// //     );
// //     b.update(ref, {
// //       ...calc,
// //       'approvedAmount': c.rel,
// //       'approvedAt': FieldValue.serverTimestamp(),
// //       'approvedBy': adminName,
// //       'updatedAt': FieldValue.serverTimestamp(),
// //     });
// //     _comHistory(b, c, 'approved', 'Approved ${money(c.rel)} for payout');
// //     _notify(
// //       b,
// //       c.repUid,
// //       'Commission approved',
// //       '${c.customer}: ${money(c.rel - c.paid)} approved and will be paid out.',
// //       type: 'commission',
// //       leadId: c.id,
// //     );
// //     await b.commit();
// //   }

// //   Future<void> payCom(
// //     _Com c,
// //     double amount,
// //     DateTime date,
// //     String method,
// //     String ref,
// //   ) async {
// //     final b = db.batch();
// //     final newPaid = _r2(c.paid + amount);
// //     final calc = _calc(
// //       cv: c.cv,
// //       customerPaid: c.rate == 0 ? 0 : c.rel / c.rate,
// //       rate: c.rate,
// //       paid: newPaid,
// //       approvedAmt: c.approvedAmount,
// //       voided: false,
// //     );
// //     b.update(db.collection('commissions').doc(c.id), {
// //       ...calc,
// //       'paidAmount': newPaid,
// //       'paidAt': Timestamp.fromDate(date),
// //       'paymentMethod': _payMethods[method] ?? method,
// //       'updatedAt': FieldValue.serverTimestamp(),
// //     });
// //     _comHistory(
// //       b,
// //       c,
// //       'paid',
// //       'Paid ${money(amount)} on ${fmtDate(date)} via ${_payMethods[method] ?? method}${ref.isEmpty ? '' : ' (ref: $ref)'}',
// //     );
// //     _notify(
// //       b,
// //       c.repUid,
// //       'Commission paid',
// //       '${money(amount)} for ${c.customer} was paid via ${_payMethods[method] ?? method} on ${fmtDate(date)}.',
// //       type: 'commission',
// //       leadId: c.id,
// //     );
// //     await b.commit();
// //   }

// //   Future<void> setComRate(_Com c, double rate, String reason) async {
// //     final b = db.batch();
// //     final calc = _calc(
// //       cv: c.cv,
// //       customerPaid: rate == 0 && c.rate == 0
// //           ? 0
// //           : (c.rate == 0 ? 0 : c.rel / c.rate),
// //       rate: rate,
// //       paid: c.paid,
// //       approvedAmt: c.approvedAmount,
// //       voided: c.manualVoid,
// //     );
// //     b.update(db.collection('commissions').doc(c.id), {
// //       ...calc,
// //       'updatedAt': FieldValue.serverTimestamp(),
// //     });
// //     _comHistory(
// //       b,
// //       c,
// //       'rate_changed',
// //       'Rate ${_pct(c.rate)} → ${_pct(rate)}${reason.isEmpty ? '' : '. $reason'}',
// //     );
// //     _notify(
// //       b,
// //       c.repUid,
// //       'Commission adjusted',
// //       '${c.customer}: rate is now ${_pct(rate)}.',
// //       type: 'commission',
// //       leadId: c.id,
// //     );
// //     await b.commit();
// //   }

// //   Future<void> voidCom(_Com c, bool voided, String reason) async {
// //     final b = db.batch();
// //     b.update(db.collection('commissions').doc(c.id), {
// //       'manualVoid': voided,
// //       'status': voided ? 'void' : (c.rel > 0 ? 'payable' : 'pending'),
// //       'updatedAt': FieldValue.serverTimestamp(),
// //     });
// //     _comHistory(
// //       b,
// //       c,
// //       voided ? 'voided' : 'restored',
// //       '${voided ? 'Voided' : 'Restored'}${reason.isEmpty ? '' : ': $reason'}',
// //     );
// //     await b.commit();
// //   }

// //   // ── settings / promos ─────────────────────────────────────────────────────
// //   Future<void> saveDefaultRate(double fraction) => db
// //       .doc('settings/commission')
// //       .set({'defaultRate': fraction}, SetOptions(merge: true));

// //   Future<void> saveEstimators(List<String> list) => db.doc('settings/team').set(
// //     {'estimators': list},
// //     SetOptions(merge: true),
// //   );

// //   Future<void> createPromo(String title, String body, bool notifyReps) async {
// //     await db.collection('promos').add({
// //       'title': title,
// //       'body': body,
// //       'active': true,
// //       'createdAt': FieldValue.serverTimestamp(),
// //       'createdBy': adminName,
// //     });
// //     if (!notifyReps) return;
// //     final approved = reps.where((r) => r.status == 'approved').toList();
// //     for (var i = 0; i < approved.length; i += 400) {
// //       final b = db.batch();
// //       for (final r in approved.skip(i).take(400)) {
// //         _notify(b, r.uid, title, body, type: 'promo');
// //       }
// //       await b.commit();
// //     }
// //   }
// // }

// // // =========================================================
// // // DIALOG FORM (one reusable form for every admin action)
// // // =========================================================
// // class _F {
// //   const _F(
// //     this.key,
// //     this.label, {
// //     this.initial = '',
// //     this.number = false,
// //     this.options,
// //     this.lines = 1,
// //     this.date = false,
// //     this.check = false,
// //     this.required = true,
// //     this.suffix,
// //   });
// //   final String key, label, initial;
// //   final bool number, date, check, required;
// //   final Map<String, String>? options;
// //   final int lines;
// //   final String? suffix;
// // }

// // InputDecoration _deco(
// //   String label, {
// //   String? error,
// //   String? suffix,
// //   IconData? icon,
// // }) {
// //   OutlineInputBorder b(Color c, [double w = 1]) => OutlineInputBorder(
// //     borderRadius: BorderRadius.circular(14),
// //     borderSide: BorderSide(color: c, width: w),
// //   );
// //   return InputDecoration(
// //     labelText: label,
// //     labelStyle: TextStyle(color: Colors.white.withOpacity(0.7)),
// //     floatingLabelStyle: const TextStyle(color: Colors.white),
// //     prefixIcon: icon == null ? null : Icon(icon, color: Colors.white70),
// //     suffixText: suffix,
// //     suffixStyle: const TextStyle(color: Colors.white70),
// //     errorText: error,
// //     filled: true,
// //     fillColor: Colors.white.withOpacity(0.08),
// //     contentPadding: const EdgeInsets.symmetric(vertical: 15, horizontal: 14),
// //     enabledBorder: b(Colors.white.withOpacity(0.18)),
// //     border: b(Colors.white.withOpacity(0.18)),
// //     focusedBorder: b(_accent, 1.6),
// //     errorBorder: b(_red),
// //     focusedErrorBorder: b(_red, 1.6),
// //   );
// // }

// // Future<Map<String, String>?> _form(
// //   BuildContext context,
// //   String title,
// //   List<_F> fields, {
// //   String confirm = 'Save',
// //   String? message,
// //   Color color = _accent,
// // }) {
// //   final vals = {for (final f in fields) f.key: f.initial};
// //   final ctrls = {
// //     for (final f in fields)
// //       if (!f.date && !f.check && f.options == null)
// //         f.key: TextEditingController(text: f.initial),
// //   };
// //   String? error;
// //   return showDialog<Map<String, String>>(
// //     context: context,
// //     builder: (ctx) => StatefulBuilder(
// //       builder: (ctx, set) {
// //         Widget field(_F f) {
// //           if (f.check) {
// //             return CheckboxListTile(
// //               value: vals[f.key] == 'true',
// //               onChanged: (v) => set(() => vals[f.key] = '${v ?? false}'),
// //               contentPadding: EdgeInsets.zero,
// //               controlAffinity: ListTileControlAffinity.leading,
// //               activeColor: _accent,
// //               title: Text(
// //                 f.label,
// //                 style: const TextStyle(color: Colors.white70, fontSize: 13.5),
// //               ),
// //             );
// //           }
// //           if (f.options != null) {
// //             final cur = f.options!.containsKey(vals[f.key])
// //                 ? vals[f.key]
// //                 : f.options!.keys.first;
// //             vals[f.key] = cur!;
// //             return DropdownButtonFormField<String>(
// //               value: cur,
// //               isExpanded: true,
// //               dropdownColor: _bgMid,
// //               style: _white,
// //               iconEnabledColor: Colors.white70,
// //               decoration: _deco(f.label),
// //               items: [
// //                 for (final e in f.options!.entries)
// //                   DropdownMenuItem(
// //                     value: e.key,
// //                     child: Text(e.value, overflow: TextOverflow.ellipsis),
// //                   ),
// //               ],
// //               onChanged: (v) => set(() => vals[f.key] = v ?? cur),
// //             );
// //           }
// //           if (f.date) {
// //             return InkWell(
// //               borderRadius: BorderRadius.circular(14),
// //               onTap: () async {
// //                 final init =
// //                     DateTime.tryParse(vals[f.key] ?? '') ?? DateTime.now();
// //                 final p = await showDatePicker(
// //                   context: ctx,
// //                   initialDate: init,
// //                   firstDate: DateTime(2020),
// //                   lastDate: DateTime.now().add(const Duration(days: 365)),
// //                   builder: (c, child) => Theme(
// //                     data: ThemeData.dark().copyWith(
// //                       colorScheme: const ColorScheme.dark(
// //                         primary: _accent,
// //                         surface: _bgMid,
// //                       ),
// //                     ),
// //                     child: child!,
// //                   ),
// //                 );
// //                 if (p != null) set(() => vals[f.key] = _iso(p));
// //               },
// //               child: InputDecorator(
// //                 decoration: _deco(f.label, icon: Icons.event_outlined),
// //                 child: Text(
// //                   vals[f.key]!.isEmpty
// //                       ? 'Select date'
// //                       : fmtDate(DateTime.parse(vals[f.key]!)),
// //                   style: _white,
// //                 ),
// //               ),
// //             );
// //           }
// //           return TextField(
// //             controller: ctrls[f.key],
// //             minLines: f.lines,
// //             maxLines: f.lines,
// //             style: _white,
// //             cursorColor: Colors.white,
// //             keyboardType: f.number
// //                 ? const TextInputType.numberWithOptions(decimal: true)
// //                 : (f.lines > 1 ? TextInputType.multiline : TextInputType.text),
// //             decoration: _deco(f.label, suffix: f.suffix),
// //           );
// //         }

// //         void submit() {
// //           final out = <String, String>{};
// //           for (final f in fields) {
// //             var v = (ctrls[f.key]?.text ?? vals[f.key] ?? '').trim();
// //             if (f.number) {
// //               v = v.replaceAll(',', '');
// //               if (v.isEmpty && !f.required) {
// //                 out[f.key] = '';
// //                 continue;
// //               }
// //               final n = double.tryParse(v);
// //               if (n == null || n < 0) {
// //                 set(() => error = '${f.label}: enter a valid number');
// //                 return;
// //               }
// //             } else if (f.required && !f.check && v.isEmpty) {
// //               set(() => error = '${f.label} is required');
// //               return;
// //             }
// //             out[f.key] = v;
// //           }
// //           Navigator.of(ctx).pop(out);
// //         }

// //         return AlertDialog(
// //           backgroundColor: _bgMid,
// //           insetPadding: const EdgeInsets.all(16),
// //           shape: RoundedRectangleBorder(
// //             borderRadius: BorderRadius.circular(22),
// //             side: BorderSide(color: Colors.white.withOpacity(0.15)),
// //           ),
// //           title: Text(
// //             title,
// //             style: const TextStyle(
// //               color: Colors.white,
// //               fontWeight: FontWeight.w800,
// //               fontSize: 19,
// //             ),
// //           ),
// //           content: SizedBox(
// //             width: 400,
// //             child: SingleChildScrollView(
// //               child: Column(
// //                 mainAxisSize: MainAxisSize.min,
// //                 crossAxisAlignment: CrossAxisAlignment.start,
// //                 children: [
// //                   if (message != null)
// //                     Padding(
// //                       padding: const EdgeInsets.only(bottom: 14),
// //                       child: Text(
// //                         message,
// //                         style: TextStyle(
// //                           color: Colors.white.withOpacity(0.72),
// //                           fontSize: 13.5,
// //                           height: 1.4,
// //                         ),
// //                       ),
// //                     ),
// //                   for (final f in fields)
// //                     Padding(
// //                       padding: const EdgeInsets.only(bottom: 12),
// //                       child: field(f),
// //                     ),
// //                   if (error != null)
// //                     Text(
// //                       error!,
// //                       style: const TextStyle(
// //                         color: Color(0xFFFFB4B4),
// //                         fontSize: 13,
// //                       ),
// //                     ),
// //                 ],
// //               ),
// //             ),
// //           ),
// //           actions: [
// //             TextButton(
// //               onPressed: () => Navigator.of(ctx).pop(),
// //               child: const Text(
// //                 'Cancel',
// //                 style: TextStyle(color: Colors.white70),
// //               ),
// //             ),
// //             FilledButton(
// //               style: FilledButton.styleFrom(
// //                 backgroundColor: color,
// //                 foregroundColor: Colors.black87,
// //               ),
// //               onPressed: submit,
// //               child: Text(
// //                 confirm,
// //                 style: const TextStyle(fontWeight: FontWeight.w800),
// //               ),
// //             ),
// //           ],
// //         );
// //       },
// //     ),
// //   );
// // }

// // Future<bool> _confirm(
// //   BuildContext c,
// //   String title,
// //   String msg, {
// //   Color color = _accent,
// //   String ok = 'Confirm',
// // }) async {
// //   final r = await showDialog<bool>(
// //     context: c,
// //     builder: (ctx) => AlertDialog(
// //       backgroundColor: _bgMid,
// //       shape: RoundedRectangleBorder(
// //         borderRadius: BorderRadius.circular(22),
// //         side: BorderSide(color: Colors.white.withOpacity(0.15)),
// //       ),
// //       title: Text(
// //         title,
// //         style: const TextStyle(
// //           color: Colors.white,
// //           fontWeight: FontWeight.w800,
// //           fontSize: 19,
// //         ),
// //       ),
// //       content: Text(
// //         msg,
// //         style: TextStyle(color: Colors.white.withOpacity(0.75), height: 1.4),
// //       ),
// //       actions: [
// //         TextButton(
// //           onPressed: () => Navigator.pop(ctx, false),
// //           child: const Text('Cancel', style: TextStyle(color: Colors.white70)),
// //         ),
// //         FilledButton(
// //           style: FilledButton.styleFrom(
// //             backgroundColor: color,
// //             foregroundColor: Colors.black87,
// //           ),
// //           onPressed: () => Navigator.pop(ctx, true),
// //           child: Text(ok, style: const TextStyle(fontWeight: FontWeight.w800)),
// //         ),
// //       ],
// //     ),
// //   );
// //   return r == true;
// // }

// // /// Runs a write with a spinner-free try/catch + toast.
// // Future<void> _guard(
// //   BuildContext c,
// //   Future<void> Function() job,
// //   String ok,
// // ) async {
// //   try {
// //     await job();
// //     _toast(c, ok);
// //   } on FirebaseException catch (e) {
// //     _toast(
// //       c,
// //       e.code == 'permission-denied'
// //           ? 'Permission denied. Check the admin Firestore rules.'
// //           : 'Failed: ${e.message ?? e.code}',
// //       error: true,
// //     );
// //   } catch (e) {
// //     _toast(c, 'Failed: $e', error: true);
// //   }
// // }

// // // =========================================================
// // // COMMISSION ACTIONS (shared by lead detail + commissions page)
// // // =========================================================
// // Future<void> _approveCom(BuildContext c, _Store s, _Com m) async {
// //   final ok = await _confirm(
// //     c,
// //     'Approve commission',
// //     'Approve ${money(m.rel - m.paid)} for payout? It is based on customer payments you have verified.',
// //     color: _green,
// //     ok: 'Approve',
// //   );
// //   if (ok && c.mounted)
// //     await _guard(c, () => s.approveCom(m), 'Commission approved');
// // }

// // Future<void> _payCom(BuildContext c, _Store s, _Com m) async {
// //   if (m.ready <= 0) {
// //     _toast(
// //       c,
// //       'Nothing approved and unpaid. Approve the commission first.',
// //       error: true,
// //     );
// //     return;
// //   }
// //   final r = await _form(
// //     c,
// //     'Mark commission as paid',
// //     [
// //       _F(
// //         'amount',
// //         'Amount paid',
// //         initial: m.ready.toStringAsFixed(2),
// //         number: true,
// //       ),
// //       _F('date', 'Payment date', initial: _iso(DateTime.now()), date: true),
// //       const _F(
// //         'method',
// //         'Payment method',
// //         options: _payMethods,
// //         initial: 'zelle',
// //       ),
// //       const _F('ref', 'Reference / note (optional)', required: false),
// //     ],
// //     message: 'Up to ${money(m.ready)} is approved and unpaid.',
// //     confirm: 'Record payment',
// //     color: _green,
// //   );
// //   if (r == null || !c.mounted) return;
// //   final amount = double.parse(r['amount']!);
// //   if (amount <= 0 || amount > m.ready + 0.005) {
// //     _toast(
// //       c,
// //       'Amount must be between \$0.01 and ${money(m.ready)}',
// //       error: true,
// //     );
// //     return;
// //   }
// //   await _guard(
// //     c,
// //     () => s.payCom(
// //       m,
// //       amount,
// //       DateTime.parse(r['date']!),
// //       r['method']!,
// //       r['ref'] ?? '',
// //     ),
// //     'Payment recorded',
// //   );
// // }

// // Future<void> _rateCom(BuildContext c, _Store s, _Com m) async {
// //   final r = await _form(
// //     c,
// //     'Adjust commission rate',
// //     [
// //       _F(
// //         'rate',
// //         'Rate',
// //         initial: (m.rate * 100).toString().replaceAll(RegExp(r'\.0$'), ''),
// //         number: true,
// //         suffix: '%',
// //       ),
// //       const _F('reason', 'Reason (kept in history)', required: false, lines: 2),
// //     ],
// //     message:
// //         'Changes this commission only. Change a rep\'s default in Representatives.',
// //   );
// //   if (r == null || !c.mounted) return;
// //   final rate = double.parse(r['rate']!);
// //   if (rate > 100) {
// //     _toast(c, 'Rate must be 0–100', error: true);
// //     return;
// //   }
// //   await _guard(
// //     c,
// //     () => s.setComRate(m, rate / 100, r['reason'] ?? ''),
// //     'Rate updated',
// //   );
// // }

// // Future<void> _voidCom(BuildContext c, _Store s, _Com m) async {
// //   final r = await _form(
// //     c,
// //     m.status == 'void' ? 'Restore commission' : 'Void commission',
// //     [const _F('reason', 'Reason', required: false, lines: 2)],
// //     confirm: m.status == 'void' ? 'Restore' : 'Void',
// //     color: m.status == 'void' ? _green : _red,
// //   );
// //   if (r == null || !c.mounted) return;
// //   await _guard(
// //     c,
// //     () => s.voidCom(m, m.status != 'void', r['reason'] ?? ''),
// //     'Updated',
// //   );
// // }

// // void _comHistoryDialog(BuildContext c, String id) {
// //   showDialog(
// //     context: c,
// //     builder: (ctx) => AlertDialog(
// //       backgroundColor: _bgMid,
// //       title: const Text(
// //         'Commission history',
// //         style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
// //       ),
// //       content: SizedBox(
// //         width: 420,
// //         child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
// //           stream: FirebaseFirestore.instance
// //               .collection('commissions')
// //               .doc(id)
// //               .collection('history')
// //               .orderBy('at', descending: true)
// //               .snapshots(),
// //           builder: (_, snap) {
// //             final docs = snap.data?.docs ?? [];
// //             if (docs.isEmpty) {
// //               return const Text(
// //                 'No entries yet.',
// //                 style: TextStyle(color: Colors.white60),
// //               );
// //             }
// //             return ListView(
// //               shrinkWrap: true,
// //               children: [for (final d in docs) _HistoryTile(d.data())],
// //             );
// //           },
// //         ),
// //       ),
// //       actions: [
// //         TextButton(
// //           onPressed: () => Navigator.pop(ctx),
// //           child: const Text('Close'),
// //         ),
// //       ],
// //     ),
// //   );
// // }

// // // =========================================================
// // // ROOT
// // // =========================================================
// // const _sections = <(IconData, String)>[
// //   (Icons.space_dashboard_outlined, 'Overview'),
// //   (Icons.assignment_outlined, 'Leads'),
// //   (Icons.payments_outlined, 'Commissions'),
// //   (Icons.groups_2_outlined, 'Representatives'),
// //   (Icons.bar_chart_rounded, 'Reports'),
// //   (Icons.tune_rounded, 'Promos & settings'),
// // ];

// // class AdminSalesDashboard extends StatefulWidget {
// //   const AdminSalesDashboard({super.key});
// //   @override
// //   State<AdminSalesDashboard> createState() => _AdminSalesDashboardState();
// // }

// // class _AdminSalesDashboardState extends State<AdminSalesDashboard> {
// //   final _store = _Store();
// //   int _sec = 0;
// //   late final Future<bool> _isAdmin = _checkAdmin();

// //   @override
// //   void initState() {
// //     super.initState();
// //     _store.start();
// //   }

// //   @override
// //   void dispose() {
// //     _store.dispose();
// //     super.dispose();
// //   }

// //   Future<bool> _checkAdmin() async {
// //     final u = FirebaseAuth.instance.currentUser;
// //     if (u == null) return false;
// //     final s = await FirebaseFirestore.instance
// //         .collection('users')
// //         .doc(u.uid)
// //         .get();
// //     final role = ((s.data()?['role'] as String?) ?? '').toLowerCase();
// //     return role == 'admin' || role == 'owner';
// //   }

// //   void _go(int i) => setState(() => _sec = i);

// //   Widget _page() {
// //     switch (_sec) {
// //       case 1:
// //         return _LeadsPage(_store);
// //       case 2:
// //         return _CommissionsPage(_store);
// //       case 4:
// //         return _ReportsPage(_store);
// //       case 5:
// //         return _SettingsPage(_store);
// //       default:
// //         return _OverviewPage(_store, _go);
// //     }
// //   }

// //   @override
// //   Widget build(BuildContext context) {
// //     return FutureBuilder<bool>(
// //       future: _isAdmin,
// //       builder: (context, snap) {
// //         if (snap.connectionState != ConnectionState.done) {
// //           return const Scaffold(
// //             backgroundColor: _bg,
// //             body: Center(child: CircularProgressIndicator()),
// //           );
// //         }
// //         if (snap.data != true) {
// //           return const Scaffold(
// //             backgroundColor: _bg,
// //             body: _Empty(
// //               Icons.lock_outline,
// //               'No access. Only the owner or an admin can open this dashboard.',
// //             ),
// //           );
// //         }
// //         final w = MediaQuery.of(context).size.width;
// //         final wide = w >= 1000;
// //         return Scaffold(
// //           backgroundColor: _bg,
// //           drawer: wide
// //               ? null
// //               : Drawer(
// //                   backgroundColor: _bgMid,
// //                   child: SafeArea(
// //                     child: _Sidebar(_sec, (i) {
// //                       Navigator.of(context).pop();
// //                       _go(i);
// //                     }, _store),
// //                   ),
// //                 ),
// //           appBar: AppBar(
// //             backgroundColor: _bgMid,
// //             foregroundColor: Colors.white,
// //             elevation: 0,
// //             automaticallyImplyLeading: !wide,
// //             title: Text(
// //               _sections[_sec].$2,
// //               style: const TextStyle(fontWeight: FontWeight.w800),
// //             ),
// //           ),
// //           body: Container(
// //             decoration: const BoxDecoration(
// //               gradient: LinearGradient(
// //                 begin: Alignment.topLeft,
// //                 end: Alignment.bottomRight,
// //                 colors: [_bg, _bgMid, _bgEnd],
// //               ),
// //             ),
// //             child: Row(
// //               children: [
// //                 if (wide)
// //                   SizedBox(width: 250, child: _Sidebar(_sec, _go, _store)),
// //                 Expanded(
// //                   child: ListenableBuilder(
// //                     listenable: _store,
// //                     builder: (context, _) {
// //                       if (_store.error != null) {
// //                         return _Empty(
// //                           Icons.error_outline,
// //                           'Could not load data:\n${_store.error}',
// //                         );
// //                       }
// //                       if (!_store.loaded) {
// //                         return const Center(child: CircularProgressIndicator());
// //                       }
// //                       if (_sec == 3) {
// //                         // The rep page manages its own scrolling / split view.
// //                         return const RepManagementPage(embedded: true);
// //                       }
// //                       return SingleChildScrollView(
// //                         key: ValueKey(_sec),
// //                         padding: EdgeInsets.all(w < 600 ? 12 : 24),
// //                         child: Center(
// //                           child: ConstrainedBox(
// //                             constraints: const BoxConstraints(maxWidth: 1240),
// //                             child: _page(),
// //                           ),
// //                         ),
// //                       );
// //                     },
// //                   ),
// //                 ),
// //               ],
// //             ),
// //           ),
// //         );
// //       },
// //     );
// //   }
// // }

// // class _Sidebar extends StatelessWidget {
// //   const _Sidebar(this.sel, this.onTap, this.store);
// //   final int sel;
// //   final ValueChanged<int> onTap;
// //   final _Store store;

// //   @override
// //   Widget build(BuildContext context) => Container(
// //     color: _bgMid,
// //     padding: const EdgeInsets.all(14),
// //     child: ListenableBuilder(
// //       listenable: store,
// //       builder: (context, _) {
// //         final newLeads = store.leads
// //             .where((l) => l.status == LeadStatus.submitted)
// //             .length;
// //         final toApprove = store.coms.where((c) => c.underReview > 0).length;
// //         final pendingReps = store.reps
// //             .where((r) => r.status == 'pending')
// //             .length;
// //         final badges = {1: newLeads, 2: toApprove, 3: pendingReps};
// //         return Column(
// //           crossAxisAlignment: CrossAxisAlignment.stretch,
// //           children: [
// //             const Padding(
// //               padding: EdgeInsets.fromLTRB(8, 6, 8, 16),
// //               child: Text(
// //                 'Twins Handyman\nSales admin',
// //                 style: TextStyle(
// //                   color: Colors.white,
// //                   fontSize: 18,
// //                   fontWeight: FontWeight.w800,
// //                   height: 1.25,
// //                 ),
// //               ),
// //             ),
// //             for (var i = 0; i < _sections.length; i++)
// //               Padding(
// //                 padding: const EdgeInsets.only(bottom: 4),
// //                 child: ListTile(
// //                   dense: true,
// //                   shape: RoundedRectangleBorder(
// //                     borderRadius: BorderRadius.circular(12),
// //                   ),
// //                   tileColor: sel == i ? _accent.withOpacity(0.22) : null,
// //                   leading: Icon(
// //                     _sections[i].$1,
// //                     color: sel == i ? Colors.white : Colors.white60,
// //                   ),
// //                   title: Text(
// //                     _sections[i].$2,
// //                     style: TextStyle(
// //                       color: sel == i ? Colors.white : Colors.white70,
// //                       fontWeight: sel == i ? FontWeight.w700 : FontWeight.w500,
// //                     ),
// //                   ),
// //                   trailing: (badges[i] ?? 0) > 0
// //                       ? Container(
// //                           padding: const EdgeInsets.symmetric(
// //                             horizontal: 8,
// //                             vertical: 2,
// //                           ),
// //                           decoration: BoxDecoration(
// //                             color: _amber,
// //                             borderRadius: BorderRadius.circular(20),
// //                           ),
// //                           child: Text(
// //                             '${badges[i]}',
// //                             style: const TextStyle(
// //                               color: Colors.black87,
// //                               fontWeight: FontWeight.w800,
// //                               fontSize: 12,
// //                             ),
// //                           ),
// //                         )
// //                       : null,
// //                   onTap: () => onTap(i),
// //                 ),
// //               ),
// //             const Spacer(),
// //             Padding(
// //               padding: const EdgeInsets.all(8),
// //               child: Text(
// //                 store.adminName,
// //                 overflow: TextOverflow.ellipsis,
// //                 style: const TextStyle(color: Colors.white38, fontSize: 12),
// //               ),
// //             ),
// //           ],
// //         );
// //       },
// //     ),
// //   );
// // }

// // // =========================================================
// // // SHARED WIDGETS
// // // =========================================================
// // class _Card extends StatelessWidget {
// //   const _Card({
// //     this.title,
// //     this.icon,
// //     required this.child,
// //     this.trailing,
// //     this.padding = const EdgeInsets.all(16),
// //   });
// //   final String? title;
// //   final IconData? icon;
// //   final Widget child;
// //   final Widget? trailing;
// //   final EdgeInsets padding;
// //   @override
// //   Widget build(BuildContext context) => Container(
// //     padding: padding,
// //     decoration: BoxDecoration(
// //       color: Colors.white.withOpacity(0.06),
// //       borderRadius: BorderRadius.circular(18),
// //       border: Border.all(color: Colors.white.withOpacity(0.10)),
// //     ),
// //     child: Column(
// //       crossAxisAlignment: CrossAxisAlignment.stretch,
// //       children: [
// //         if (title != null) ...[
// //           Row(
// //             children: [
// //               if (icon != null) ...[
// //                 Icon(icon, color: _accent, size: 18),
// //                 const SizedBox(width: 8),
// //               ],
// //               Expanded(
// //                 child: Text(
// //                   title!,
// //                   style: const TextStyle(
// //                     color: Colors.white,
// //                     fontWeight: FontWeight.w800,
// //                     fontSize: 15,
// //                   ),
// //                 ),
// //               ),
// //               if (trailing != null) trailing!,
// //             ],
// //           ),
// //           const SizedBox(height: 12),
// //         ],
// //         child,
// //       ],
// //     ),
// //   );
// // }

// // class _Empty extends StatelessWidget {
// //   const _Empty(this.icon, this.text);
// //   final IconData icon;
// //   final String text;
// //   @override
// //   Widget build(BuildContext context) => Center(
// //     child: Padding(
// //       padding: const EdgeInsets.all(28),
// //       child: Column(
// //         mainAxisSize: MainAxisSize.min,
// //         children: [
// //           Icon(icon, size: 38, color: Colors.white38),
// //           const SizedBox(height: 10),
// //           Text(
// //             text,
// //             textAlign: TextAlign.center,
// //             style: const TextStyle(color: Colors.white60, height: 1.4),
// //           ),
// //         ],
// //       ),
// //     ),
// //   );
// // }

// // class _Grid extends StatelessWidget {
// //   const _Grid(this.children, {this.minW = 230});
// //   final List<Widget> children;
// //   final double minW;
// //   @override
// //   Widget build(BuildContext context) => LayoutBuilder(
// //     builder: (_, b) {
// //       final cols = math.max(
// //         1,
// //         math.min(children.length, (b.maxWidth / minW).floor()),
// //       );
// //       final w = (b.maxWidth - (cols - 1) * 12) / cols;
// //       return Wrap(
// //         spacing: 12,
// //         runSpacing: 12,
// //         children: [for (final c in children) SizedBox(width: w, child: c)],
// //       );
// //     },
// //   );
// // }

// // class _Kpi extends StatelessWidget {
// //   const _Kpi(
// //     this.label,
// //     this.value,
// //     this.icon,
// //     this.color, {
// //     this.sub,
// //     this.onTap,
// //   });
// //   final String label, value;
// //   final String? sub;
// //   final IconData icon;
// //   final Color color;
// //   final VoidCallback? onTap;
// //   @override
// //   Widget build(BuildContext context) => InkWell(
// //     borderRadius: BorderRadius.circular(18),
// //     onTap: onTap,
// //     child: _Card(
// //       child: Row(
// //         children: [
// //           Container(
// //             width: 42,
// //             height: 42,
// //             decoration: BoxDecoration(
// //               color: color.withOpacity(0.16),
// //               borderRadius: BorderRadius.circular(12),
// //             ),
// //             child: Icon(icon, color: color, size: 21),
// //           ),
// //           const SizedBox(width: 12),
// //           Expanded(
// //             child: Column(
// //               crossAxisAlignment: CrossAxisAlignment.start,
// //               children: [
// //                 FittedBox(
// //                   fit: BoxFit.scaleDown,
// //                   alignment: Alignment.centerLeft,
// //                   child: Text(
// //                     value,
// //                     style: const TextStyle(
// //                       color: Colors.white,
// //                       fontSize: 21,
// //                       fontWeight: FontWeight.w800,
// //                     ),
// //                   ),
// //                 ),
// //                 Text(
// //                   label,
// //                   style: const TextStyle(color: Colors.white60, fontSize: 12.5),
// //                 ),
// //                 if (sub != null)
// //                   Text(sub!, style: TextStyle(color: color, fontSize: 11.5)),
// //               ],
// //             ),
// //           ),
// //         ],
// //       ),
// //     ),
// //   );
// // }

// // class _Pill extends StatelessWidget {
// //   const _Pill(this.text, this.color);
// //   final String text;
// //   final Color color;
// //   @override
// //   Widget build(BuildContext context) => Container(
// //     padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
// //     decoration: BoxDecoration(
// //       color: color.withOpacity(0.16),
// //       borderRadius: BorderRadius.circular(20),
// //       border: Border.all(color: color.withOpacity(0.5)),
// //     ),
// //     child: Text(
// //       text,
// //       style: TextStyle(
// //         color: color,
// //         fontSize: 11.5,
// //         fontWeight: FontWeight.w700,
// //       ),
// //     ),
// //   );
// // }

// // class _Btn extends StatelessWidget {
// //   const _Btn(
// //     this.label,
// //     this.icon,
// //     this.color,
// //     this.onTap, {
// //     this.filled = false,
// //   });
// //   final String label;
// //   final IconData icon;
// //   final Color color;
// //   final VoidCallback? onTap;
// //   final bool filled;
// //   @override
// //   Widget build(BuildContext context) => Opacity(
// //     opacity: onTap == null ? 0.5 : 1,
// //     child: Material(
// //       color: filled ? color : color.withOpacity(0.10),
// //       borderRadius: BorderRadius.circular(12),
// //       child: InkWell(
// //         borderRadius: BorderRadius.circular(12),
// //         onTap: onTap,
// //         child: Container(
// //           padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
// //           decoration: BoxDecoration(
// //             borderRadius: BorderRadius.circular(12),
// //             border: Border.all(color: filled ? color : color.withOpacity(0.6)),
// //           ),
// //           child: Row(
// //             mainAxisSize: MainAxisSize.min,
// //             children: [
// //               Icon(icon, size: 17, color: filled ? Colors.black87 : color),
// //               const SizedBox(width: 7),
// //               Text(
// //                 label,
// //                 style: TextStyle(
// //                   color: filled ? Colors.black87 : color,
// //                   fontWeight: FontWeight.w800,
// //                   fontSize: 13,
// //                 ),
// //               ),
// //             ],
// //           ),
// //         ),
// //       ),
// //     ),
// //   );
// // }

// // class _KV extends StatelessWidget {
// //   const _KV(this.k, this.v, {this.color, this.onCopy});
// //   final String k, v;
// //   final Color? color;
// //   final bool? onCopy;
// //   @override
// //   Widget build(BuildContext context) => Padding(
// //     padding: const EdgeInsets.symmetric(vertical: 4),
// //     child: Row(
// //       crossAxisAlignment: CrossAxisAlignment.start,
// //       children: [
// //         SizedBox(
// //           width: 120,
// //           child: Text(
// //             k,
// //             style: const TextStyle(color: Colors.white54, fontSize: 13),
// //           ),
// //         ),
// //         Expanded(
// //           child: GestureDetector(
// //             onLongPress: onCopy == true
// //                 ? () {
// //                     Clipboard.setData(ClipboardData(text: v));
// //                     _toast(context, 'Copied');
// //                   }
// //                 : null,
// //             child: Text(
// //               v,
// //               style: TextStyle(
// //                 color: color ?? Colors.white,
// //                 fontSize: 13.5,
// //                 fontWeight: FontWeight.w600,
// //               ),
// //             ),
// //           ),
// //         ),
// //       ],
// //     ),
// //   );
// // }

// // class _Title extends StatelessWidget {
// //   const _Title(this.text, {this.trailing});
// //   final String text;
// //   final Widget? trailing;
// //   @override
// //   Widget build(BuildContext context) => Padding(
// //     padding: const EdgeInsets.only(top: 22, bottom: 10),
// //     child: Row(
// //       children: [
// //         Expanded(
// //           child: Text(
// //             text,
// //             style: const TextStyle(
// //               color: Colors.white,
// //               fontSize: 17,
// //               fontWeight: FontWeight.w800,
// //             ),
// //           ),
// //         ),
// //         if (trailing != null) trailing!,
// //       ],
// //     ),
// //   );
// // }

// // class _HistoryTile extends StatelessWidget {
// //   const _HistoryTile(this.d);
// //   final Map<String, dynamic> d;
// //   @override
// //   Widget build(BuildContext context) {
// //     final at = _ts(d['at']);
// //     return Padding(
// //       padding: const EdgeInsets.symmetric(vertical: 6),
// //       child: Row(
// //         crossAxisAlignment: CrossAxisAlignment.start,
// //         children: [
// //           Container(
// //             width: 8,
// //             height: 8,
// //             margin: const EdgeInsets.only(top: 6, right: 10),
// //             decoration: const BoxDecoration(
// //               color: _accent,
// //               shape: BoxShape.circle,
// //             ),
// //           ),
// //           Expanded(
// //             child: Column(
// //               crossAxisAlignment: CrossAxisAlignment.start,
// //               children: [
// //                 Text(
// //                   '${d['message'] ?? d['action'] ?? ''}',
// //                   style: const TextStyle(color: Colors.white, fontSize: 13.5),
// //                 ),
// //                 Text(
// //                   '${d['by'] ?? ''}${at == null ? '' : '  ·  ${fmtDate(at)}, ${timeAgo(at)}'}',
// //                   style: const TextStyle(color: Colors.white38, fontSize: 11.5),
// //                 ),
// //               ],
// //             ),
// //           ),
// //         ],
// //       ),
// //     );
// //   }
// // }

// // class _MonthBars extends StatelessWidget {
// //   const _MonthBars(this.labels, this.a, this.b);
// //   final List<String> labels;
// //   final List<double> a, b;
// //   @override
// //   Widget build(BuildContext context) {
// //     final mx = [...a, ...b].fold<double>(1, math.max);
// //     double h(double v) => math.max(3, v / mx * 100);
// //     return SizedBox(
// //       height: 150,
// //       child: Row(
// //         crossAxisAlignment: CrossAxisAlignment.end,
// //         children: [
// //           for (var i = 0; i < labels.length; i++)
// //             Expanded(
// //               child: Column(
// //                 mainAxisAlignment: MainAxisAlignment.end,
// //                 children: [
// //                   Row(
// //                     mainAxisAlignment: MainAxisAlignment.center,
// //                     crossAxisAlignment: CrossAxisAlignment.end,
// //                     children: [
// //                       Container(
// //                         width: 12,
// //                         height: h(a[i]),
// //                         decoration: BoxDecoration(
// //                           color: _accent,
// //                           borderRadius: BorderRadius.circular(4),
// //                         ),
// //                       ),
// //                       const SizedBox(width: 3),
// //                       Container(
// //                         width: 12,
// //                         height: h(b[i]),
// //                         decoration: BoxDecoration(
// //                           color: _green,
// //                           borderRadius: BorderRadius.circular(4),
// //                         ),
// //                       ),
// //                     ],
// //                   ),
// //                   const SizedBox(height: 6),
// //                   Text(
// //                     labels[i],
// //                     style: const TextStyle(
// //                       color: Colors.white60,
// //                       fontSize: 11.5,
// //                     ),
// //                   ),
// //                 ],
// //               ),
// //             ),
// //         ],
// //       ),
// //     );
// //   }
// // }

// // // =========================================================
// // // 0 · OVERVIEW
// // // =========================================================
// // class _OverviewPage extends StatelessWidget {
// //   const _OverviewPage(this.s, this.go);
// //   final _Store s;
// //   final ValueChanged<int> go;

// //   @override
// //   Widget build(BuildContext context) {
// //     final now = DateTime.now();
// //     final leads = s.leads;
// //     final won = leads.where((l) => LeadStatus.isWon(l.status)).toList();
// //     final open = leads.where((l) => LeadStatus.isOpen(l.status)).length;
// //     final wonValue = won.fold(0.0, (a, l) => a + l.contract);
// //     final collected = leads.fold(0.0, (a, l) => a + l.paid);
// //     final review = s.coms.fold(0.0, (a, c) => a + c.underReview);
// //     final ready = s.coms.fold(0.0, (a, c) => a + c.ready);
// //     final paidOut = s.coms.fold(0.0, (a, c) => a + c.paid);
// //     final todayN = leads
// //         .where(
// //           (l) =>
// //               l.created.year == now.year &&
// //               l.created.month == now.month &&
// //               l.created.day == now.day,
// //         )
// //         .length;

// //     final months = List.generate(
// //       6,
// //       (i) => DateTime(now.year, now.month - 5 + i, 1),
// //     );
// //     final subm = <double>[], wn = <double>[];
// //     for (final m in months) {
// //       final inM = leads.where(
// //         (l) => l.created.year == m.year && l.created.month == m.month,
// //       );
// //       subm.add(inM.length.toDouble());
// //       wn.add(inM.where((l) => LeadStatus.isWon(l.status)).length.toDouble());
// //     }

// //     final byRep = <String, List<double>>{}; // uid -> [leads, won, value]
// //     for (final l in leads.where((l) => l.created.year == now.year)) {
// //       final r = byRep.putIfAbsent(l.repUid, () => [0, 0, 0]);
// //       r[0]++;
// //       if (LeadStatus.isWon(l.status)) {
// //         r[1]++;
// //         r[2] += l.contract;
// //       }
// //     }
// //     final top = byRep.entries.toList()
// //       ..sort((a, b) => b.value[2].compareTo(a.value[2]));
// //     final fresh = leads
// //         .where((l) => l.status == LeadStatus.submitted)
// //         .take(6)
// //         .toList();
// //     final toApprove = s.coms.where((c) => c.underReview > 0).take(5).toList();
// //     final stages = [
// //       for (final st in LeadStatus.flow)
// //         MapEntry(st, leads.where((l) => l.status == st).length),
// //     ];
// //     final maxStage = stages.fold<int>(1, (a, e) => math.max(a, e.value));

// //     return Column(
// //       crossAxisAlignment: CrossAxisAlignment.start,
// //       children: [
// //         _Grid([
// //           _Kpi(
// //             'New leads today',
// //             '$todayN',
// //             Icons.bolt_rounded,
// //             _amber,
// //             sub:
// //                 '${leads.where((l) => l.status == LeadStatus.submitted).length} awaiting first contact',
// //             onTap: () => go(1),
// //           ),
// //           _Kpi(
// //             'Total leads',
// //             '${leads.length}',
// //             Icons.assignment_outlined,
// //             _accent,
// //             sub: '$open open',
// //           ),
// //           _Kpi(
// //             'Jobs won',
// //             '${won.length}',
// //             Icons.emoji_events_outlined,
// //             _cyan,
// //             sub:
// //                 '${leads.isEmpty ? 0 : (won.length / leads.length * 100).round()}% conversion',
// //           ),
// //           _Kpi(
// //             'Won contract value',
// //             money(wonValue, cents: false),
// //             Icons.handshake_outlined,
// //             _green,
// //           ),
// //           _Kpi(
// //             'Customer payments (verified)',
// //             money(collected, cents: false),
// //             Icons.account_balance_outlined,
// //             _cyan,
// //           ),
// //           _Kpi(
// //             'Commissions to approve',
// //             money(review),
// //             Icons.fact_check_outlined,
// //             _amber,
// //             onTap: () => go(2),
// //           ),
// //           _Kpi(
// //             'Approved, unpaid',
// //             money(ready),
// //             Icons.account_balance_wallet_outlined,
// //             _orange,
// //             onTap: () => go(2),
// //           ),
// //           _Kpi(
// //             'Commissions paid',
// //             money(paidOut),
// //             Icons.savings_outlined,
// //             _green,
// //           ),
// //         ]),
// //         LayoutBuilder(
// //           builder: (_, b) {
// //             final two = b.maxWidth >= 860;
// //             final attention = _Card(
// //               title: 'Needs attention',
// //               icon: Icons.notifications_active_outlined,
// //               child: Column(
// //                 crossAxisAlignment: CrossAxisAlignment.start,
// //                 children: [
// //                   const Text(
// //                     'New leads to contact',
// //                     style: TextStyle(color: Colors.white60, fontSize: 12.5),
// //                   ),
// //                   const SizedBox(height: 6),
// //                   if (fresh.isEmpty)
// //                     const Text(
// //                       'Nothing waiting. Nice.',
// //                       style: TextStyle(color: Colors.white38),
// //                     )
// //                   else
// //                     for (final l in fresh)
// //                       ListTile(
// //                         dense: true,
// //                         contentPadding: EdgeInsets.zero,
// //                         title: Text(l.customer, style: _white),
// //                         subtitle: Text(
// //                           '${l.service} • ${l.repName} • ${timeAgo(l.created)}',
// //                           style: const TextStyle(
// //                             color: Colors.white54,
// //                             fontSize: 12,
// //                           ),
// //                         ),
// //                         trailing: const Icon(
// //                           Icons.chevron_right,
// //                           color: Colors.white38,
// //                         ),
// //                         onTap: () => _openLead(context, s, l.id),
// //                       ),
// //                   const Divider(color: Colors.white12, height: 24),
// //                   const Text(
// //                     'Commissions awaiting approval',
// //                     style: TextStyle(color: Colors.white60, fontSize: 12.5),
// //                   ),
// //                   const SizedBox(height: 6),
// //                   if (toApprove.isEmpty)
// //                     const Text('None.', style: TextStyle(color: Colors.white38))
// //                   else
// //                     for (final c in toApprove)
// //                       ListTile(
// //                         dense: true,
// //                         contentPadding: EdgeInsets.zero,
// //                         title: Text(
// //                           '${s.repLabel(c.repUid, 'Rep')} · ${c.customer}',
// //                           style: _white,
// //                         ),
// //                         subtitle: Text(
// //                           money(c.underReview),
// //                           style: const TextStyle(color: _amber, fontSize: 12.5),
// //                         ),
// //                         trailing: TextButton(
// //                           onPressed: () => _approveCom(context, s, c),
// //                           child: const Text('Approve'),
// //                         ),
// //                       ),
// //                 ],
// //               ),
// //             );
// //             final trend = _Card(
// //               title: 'Last 6 months',
// //               icon: Icons.show_chart_rounded,
// //               child: Column(
// //                 children: [
// //                   _MonthBars([for (final m in months) monthName(m)], subm, wn),
// //                   const SizedBox(height: 10),
// //                   const Row(
// //                     mainAxisAlignment: MainAxisAlignment.center,
// //                     children: [
// //                       _Dot(_accent, 'Leads submitted'),
// //                       SizedBox(width: 16),
// //                       _Dot(_green, 'Won'),
// //                     ],
// //                   ),
// //                 ],
// //               ),
// //             );
// //             return Padding(
// //               padding: const EdgeInsets.only(top: 16),
// //               child: two
// //                   ? Row(
// //                       crossAxisAlignment: CrossAxisAlignment.start,
// //                       children: [
// //                         Expanded(child: attention),
// //                         const SizedBox(width: 12),
// //                         Expanded(child: trend),
// //                       ],
// //                     )
// //                   : Column(
// //                       children: [attention, const SizedBox(height: 12), trend],
// //                     ),
// //             );
// //           },
// //         ),
// //         const SizedBox(height: 12),
// //         LayoutBuilder(
// //           builder: (_, b) {
// //             final two = b.maxWidth >= 860;
// //             final pipe = _Card(
// //               title: 'Pipeline',
// //               icon: Icons.filter_alt_outlined,
// //               child: Column(
// //                 children: [
// //                   for (final e in stages)
// //                     Padding(
// //                       padding: const EdgeInsets.symmetric(vertical: 4),
// //                       child: Row(
// //                         children: [
// //                           SizedBox(
// //                             width: 120,
// //                             child: Text(
// //                               LeadStatus.label(e.key),
// //                               style: const TextStyle(
// //                                 color: Colors.white70,
// //                                 fontSize: 13,
// //                               ),
// //                             ),
// //                           ),
// //                           Expanded(
// //                             child: ClipRRect(
// //                               borderRadius: BorderRadius.circular(6),
// //                               child: LinearProgressIndicator(
// //                                 value: e.value / maxStage,
// //                                 minHeight: 10,
// //                                 backgroundColor: Colors.white10,
// //                                 color: LeadStatus.color(e.key),
// //                               ),
// //                             ),
// //                           ),
// //                           SizedBox(
// //                             width: 34,
// //                             child: Text(
// //                               '${e.value}',
// //                               textAlign: TextAlign.right,
// //                               style: _white,
// //                             ),
// //                           ),
// //                         ],
// //                       ),
// //                     ),
// //                 ],
// //               ),
// //             );
// //             final reps = _Card(
// //               title: 'Top representatives · ${now.year}',
// //               icon: Icons.military_tech_outlined,
// //               trailing: TextButton(
// //                 onPressed: () => go(4),
// //                 child: const Text('Full report'),
// //               ),
// //               child: top.isEmpty
// //                   ? const Text(
// //                       'No data yet.',
// //                       style: TextStyle(color: Colors.white38),
// //                     )
// //                   : Column(
// //                       children: [
// //                         for (var i = 0; i < math.min(5, top.length); i++)
// //                           ListTile(
// //                             dense: true,
// //                             contentPadding: EdgeInsets.zero,
// //                             leading: CircleAvatar(
// //                               radius: 14,
// //                               backgroundColor: _accent.withOpacity(0.25),
// //                               child: Text(
// //                                 '${i + 1}',
// //                                 style: const TextStyle(
// //                                   color: Colors.white,
// //                                   fontSize: 12,
// //                                 ),
// //                               ),
// //                             ),
// //                             title: Text(
// //                               s.repLabel(top[i].key, 'Unknown rep'),
// //                               style: _white,
// //                             ),
// //                             subtitle: Text(
// //                               '${top[i].value[0].toInt()} leads • ${top[i].value[1].toInt()} won',
// //                               style: const TextStyle(
// //                                 color: Colors.white54,
// //                                 fontSize: 12,
// //                               ),
// //                             ),
// //                             trailing: Text(
// //                               money(top[i].value[2], cents: false),
// //                               style: const TextStyle(
// //                                 color: _green,
// //                                 fontWeight: FontWeight.w800,
// //                               ),
// //                             ),
// //                           ),
// //                       ],
// //                     ),
// //             );
// //             return two
// //                 ? Row(
// //                     crossAxisAlignment: CrossAxisAlignment.start,
// //                     children: [
// //                       Expanded(child: pipe),
// //                       const SizedBox(width: 12),
// //                       Expanded(child: reps),
// //                     ],
// //                   )
// //                 : Column(children: [pipe, const SizedBox(height: 12), reps]);
// //           },
// //         ),
// //       ],
// //     );
// //   }
// // }

// // class _Dot extends StatelessWidget {
// //   const _Dot(this.color, this.text);
// //   final Color color;
// //   final String text;
// //   @override
// //   Widget build(BuildContext context) => Row(
// //     children: [
// //       Container(
// //         width: 10,
// //         height: 10,
// //         decoration: BoxDecoration(color: color, shape: BoxShape.circle),
// //       ),
// //       const SizedBox(width: 6),
// //       Text(text, style: const TextStyle(color: Colors.white60, fontSize: 12)),
// //     ],
// //   );
// // }

// // // =========================================================
// // // 1 · LEADS
// // // =========================================================
// // List<List<dynamic>> _leadRows(_Store s, Iterable<_Lead> list) => [
// //   [
// //     'Lead ID',
// //     'Submitted',
// //     'Rep ID',
// //     'Rep',
// //     'Customer',
// //     'Phone',
// //     'Email',
// //     'Address',
// //     'Service',
// //     'Budget min',
// //     'Budget max',
// //     'Status',
// //     'Assigned to',
// //     'Estimate',
// //     'Contract value',
// //     'Customer paid (verified)',
// //     'Last updated',
// //   ],
// //   for (final l in list)
// //     [
// //       l.id,
// //       fmtDate(l.created),
// //       l.repId,
// //       s.repLabel(l.repUid, l.repName),
// //       l.customer,
// //       l.phone,
// //       l.email,
// //       l.address,
// //       l.service,
// //       l.budgetMin,
// //       l.budgetMax,
// //       LeadStatus.label(l.status),
// //       l.assigned,
// //       l.estimate,
// //       l.contract,
// //       l.paid,
// //       fmtDate(l.updated),
// //     ],
// // ];

// // class _LeadsPage extends StatefulWidget {
// //   const _LeadsPage(this.s);
// //   final _Store s;
// //   @override
// //   State<_LeadsPage> createState() => _LeadsPageState();
// // }

// // class _LeadsPageState extends State<_LeadsPage> {
// //   String _q = '', _status = 'all', _rep = 'all', _assigned = 'all';
// //   int _limit = 40;

// //   List<_Lead> get _filtered {
// //     final q = _q.toLowerCase();
// //     return widget.s.leads.where((l) {
// //       if (_status == 'open' && !LeadStatus.isOpen(l.status)) return false;
// //       if (_status != 'all' && _status != 'open' && l.status != _status)
// //         return false;
// //       if (_rep != 'all' && l.repUid != _rep) return false;
// //       if (_assigned == 'none' && l.assigned.isNotEmpty) return false;
// //       if (_assigned != 'all' && _assigned != 'none' && l.assigned != _assigned)
// //         return false;
// //       if (q.isEmpty) return true;
// //       return l.customer.toLowerCase().contains(q) ||
// //           l.phone.contains(q) ||
// //           l.address.toLowerCase().contains(q) ||
// //           l.service.toLowerCase().contains(q) ||
// //           l.repName.toLowerCase().contains(q) ||
// //           l.repId.toLowerCase().contains(q);
// //     }).toList();
// //   }

// //   Widget _dd(
// //     String label,
// //     String value,
// //     Map<String, String> opts,
// //     ValueChanged<String> on,
// //   ) => DropdownButtonFormField<String>(
// //     value: opts.containsKey(value) ? value : opts.keys.first,
// //     isExpanded: true,
// //     dropdownColor: _bgMid,
// //     style: _white,
// //     iconEnabledColor: Colors.white70,
// //     decoration: _deco(label),
// //     items: [
// //       for (final e in opts.entries)
// //         DropdownMenuItem(
// //           value: e.key,
// //           child: Text(e.value, overflow: TextOverflow.ellipsis),
// //         ),
// //     ],
// //     onChanged: (v) => setState(() {
// //       on(v ?? 'all');
// //       _limit = 40;
// //     }),
// //   );

// //   @override
// //   Widget build(BuildContext context) {
// //     final s = widget.s;
// //     final list = _filtered;
// //     final shown = list.take(_limit).toList();
// //     final statusOpts = {
// //       'all': 'All statuses',
// //       'open': 'All open',
// //       for (final st in [
// //         ...LeadStatus.flow,
// //         LeadStatus.lost,
// //         LeadStatus.rejected,
// //       ])
// //         st: LeadStatus.label(st),
// //     };
// //     final repOpts = {
// //       'all': 'All reps',
// //       for (final r in s.reps.where(
// //         (r) => r.status == 'approved' || r.status == 'suspended',
// //       ))
// //         r.uid: r.name,
// //     };
// //     final asnOpts = {
// //       'all': 'Anyone',
// //       'none': 'Unassigned',
// //       for (final e in s.estimators) e: e,
// //     };

// //     return Column(
// //       crossAxisAlignment: CrossAxisAlignment.start,
// //       children: [
// //         _Card(
// //           child: Column(
// //             children: [
// //               TextField(
// //                 style: _white,
// //                 cursorColor: Colors.white,
// //                 onChanged: (v) => setState(() {
// //                   _q = v.trim();
// //                   _limit = 40;
// //                 }),
// //                 decoration: _deco(
// //                   'Search customer, phone, address, service, rep',
// //                   icon: Icons.search,
// //                 ),
// //               ),
// //               const SizedBox(height: 12),
// //               _Grid([
// //                 _dd('Status', _status, statusOpts, (v) => _status = v),
// //                 _dd('Representative', _rep, repOpts, (v) => _rep = v),
// //                 _dd('Assigned to', _assigned, asnOpts, (v) => _assigned = v),
// //               ], minW: 220),
// //               const SizedBox(height: 12),
// //               Row(
// //                 children: [
// //                   Expanded(
// //                     child: Text(
// //                       '${list.length} lead${list.length == 1 ? '' : 's'}',
// //                       style: const TextStyle(color: Colors.white60),
// //                     ),
// //                   ),
// //                   _Btn(
// //                     'Export CSV',
// //                     Icons.download_rounded,
// //                     _accent,
// //                     list.isEmpty
// //                         ? null
// //                         : () => _export(
// //                             context,
// //                             'leads_${_iso(DateTime.now())}',
// //                             _leadRows(s, list),
// //                           ),
// //                   ),
// //                 ],
// //               ),
// //             ],
// //           ),
// //         ),
// //         const SizedBox(height: 12),
// //         if (list.isEmpty)
// //           const _Card(
// //             child: _Empty(Icons.search_off, 'No leads match these filters.'),
// //           )
// //         else ...[
// //           LayoutBuilder(
// //             builder: (_, b) {
// //               final wide = b.maxWidth >= 900;
// //               return Column(
// //                 children: [
// //                   if (wide)
// //                     const Padding(
// //                       padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
// //                       child: Row(
// //                         children: [
// //                           Expanded(flex: 3, child: _H('Customer')),
// //                           Expanded(flex: 2, child: _H('Service')),
// //                           Expanded(flex: 2, child: _H('Rep')),
// //                           Expanded(flex: 2, child: _H('Status')),
// //                           Expanded(flex: 2, child: _H('Assigned')),
// //                           Expanded(flex: 2, child: _H('Contract')),
// //                           Expanded(flex: 2, child: _H('Submitted')),
// //                         ],
// //                       ),
// //                     ),
// //                   for (final l in shown) _LeadRow(s, l, wide),
// //                 ],
// //               );
// //             },
// //           ),
// //           if (list.length > shown.length)
// //             Padding(
// //               padding: const EdgeInsets.only(top: 6),
// //               child: Center(
// //                 child: TextButton(
// //                   onPressed: () => setState(() => _limit += 40),
// //                   child: Text('Show more (${list.length - shown.length} left)'),
// //                 ),
// //               ),
// //             ),
// //         ],
// //       ],
// //     );
// //   }
// // }

// // class _H extends StatelessWidget {
// //   const _H(this.t);
// //   final String t;
// //   @override
// //   Widget build(BuildContext context) => Text(
// //     t.toUpperCase(),
// //     style: const TextStyle(
// //       color: Colors.white38,
// //       fontSize: 11,
// //       letterSpacing: 0.8,
// //       fontWeight: FontWeight.w700,
// //     ),
// //   );
// // }

// // class _LeadRow extends StatelessWidget {
// //   const _LeadRow(this.s, this.l, this.wide);
// //   final _Store s;
// //   final _Lead l;
// //   final bool wide;
// //   @override
// //   Widget build(BuildContext context) {
// //     final status = _Pill(
// //       LeadStatus.label(l.status),
// //       LeadStatus.color(l.status),
// //     );
// //     return Padding(
// //       padding: const EdgeInsets.only(bottom: 8),
// //       child: InkWell(
// //         borderRadius: BorderRadius.circular(16),
// //         onTap: () => _openLead(context, s, l.id),
// //         child: _Card(
// //           padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
// //           child: wide
// //               ? Row(
// //                   children: [
// //                     Expanded(
// //                       flex: 3,
// //                       child: Column(
// //                         crossAxisAlignment: CrossAxisAlignment.start,
// //                         children: [
// //                           Text(
// //                             l.customer,
// //                             style: const TextStyle(
// //                               color: Colors.white,
// //                               fontWeight: FontWeight.w700,
// //                             ),
// //                           ),
// //                           Text(
// //                             l.phone,
// //                             style: const TextStyle(
// //                               color: Colors.white54,
// //                               fontSize: 12,
// //                             ),
// //                           ),
// //                         ],
// //                       ),
// //                     ),
// //                     Expanded(
// //                       flex: 2,
// //                       child: Text(
// //                         l.service,
// //                         style: const TextStyle(
// //                           color: Colors.white70,
// //                           fontSize: 13,
// //                         ),
// //                       ),
// //                     ),
// //                     Expanded(
// //                       flex: 2,
// //                       child: Text(
// //                         s.repLabel(l.repUid, l.repName),
// //                         style: const TextStyle(
// //                           color: Colors.white70,
// //                           fontSize: 13,
// //                         ),
// //                         overflow: TextOverflow.ellipsis,
// //                       ),
// //                     ),
// //                     Expanded(
// //                       flex: 2,
// //                       child: Align(
// //                         alignment: Alignment.centerLeft,
// //                         child: status,
// //                       ),
// //                     ),
// //                     Expanded(
// //                       flex: 2,
// //                       child: Text(
// //                         l.assigned.isEmpty ? '—' : l.assigned,
// //                         style: TextStyle(
// //                           color: l.assigned.isEmpty ? _amber : Colors.white70,
// //                           fontSize: 13,
// //                         ),
// //                       ),
// //                     ),
// //                     Expanded(
// //                       flex: 2,
// //                       child: Text(
// //                         l.contract > 0
// //                             ? money(l.contract, cents: false)
// //                             : l.budget,
// //                         style: const TextStyle(color: _cyan, fontSize: 13),
// //                       ),
// //                     ),
// //                     Expanded(
// //                       flex: 2,
// //                       child: Text(
// //                         fmtDate(l.created),
// //                         style: const TextStyle(
// //                           color: Colors.white54,
// //                           fontSize: 12.5,
// //                         ),
// //                       ),
// //                     ),
// //                   ],
// //                 )
// //               : Column(
// //                   crossAxisAlignment: CrossAxisAlignment.start,
// //                   children: [
// //                     Row(
// //                       children: [
// //                         Expanded(
// //                           child: Text(
// //                             l.customer,
// //                             style: const TextStyle(
// //                               color: Colors.white,
// //                               fontWeight: FontWeight.w700,
// //                               fontSize: 15.5,
// //                             ),
// //                           ),
// //                         ),
// //                         status,
// //                       ],
// //                     ),
// //                     const SizedBox(height: 4),
// //                     Text(
// //                       '${l.service}  •  ${l.contract > 0 ? money(l.contract, cents: false) : l.budget}',
// //                       style: const TextStyle(
// //                         color: Colors.white60,
// //                         fontSize: 13,
// //                       ),
// //                     ),
// //                     Text(
// //                       '${s.repLabel(l.repUid, l.repName)}  •  ${l.assigned.isEmpty ? 'Unassigned' : l.assigned}  •  ${timeAgo(l.created)}',
// //                       style: const TextStyle(
// //                         color: Colors.white38,
// //                         fontSize: 12,
// //                       ),
// //                     ),
// //                   ],
// //                 ),
// //         ),
// //       ),
// //     );
// //   }
// // }

// // // =========================================================
// // // LEAD DETAIL (dialog, full-screen-ish on phones)
// // // =========================================================
// // void _openLead(BuildContext c, _Store s, String id) {
// //   final size = MediaQuery.of(c).size;
// //   showDialog(
// //     context: c,
// //     builder: (_) => Dialog(
// //       backgroundColor: _bgMid,
// //       insetPadding: EdgeInsets.all(size.width < 700 ? 8 : 24),
// //       shape: RoundedRectangleBorder(
// //         borderRadius: BorderRadius.circular(24),
// //         side: BorderSide(color: Colors.white.withOpacity(0.12)),
// //       ),
// //       child: ConstrainedBox(
// //         constraints: BoxConstraints(
// //           maxWidth: 1040,
// //           maxHeight: size.height * 0.93,
// //         ),
// //         child: _LeadDetail(s, id),
// //       ),
// //     ),
// //   );
// // }

// // class _LeadDetail extends StatelessWidget {
// //   const _LeadDetail(this.s, this.id);
// //   final _Store s;
// //   final String id;

// //   Future<void> _status(BuildContext c, _Lead l) async {
// //     final r = await _form(c, 'Update status', [
// //       _F(
// //         'status',
// //         'New status',
// //         initial: l.status,
// //         options: {
// //           for (final st in [
// //             ...LeadStatus.flow,
// //             LeadStatus.lost,
// //             LeadStatus.rejected,
// //           ])
// //             st: LeadStatus.label(st),
// //         },
// //       ),
// //       const _F(
// //         'note',
// //         'Note / reason (shown to the rep if lost or rejected)',
// //         required: false,
// //         lines: 2,
// //       ),
// //     ], confirm: 'Update');
// //     if (r == null || !c.mounted) return;
// //     final st = r['status']!;
// //     if (st == l.status && (r['note'] ?? '').isEmpty) return;
// //     if (LeadStatus.isWon(st) && l.contract <= 0) {
// //       _toast(
// //         c,
// //         'Record the approved contract value first (Estimate & contract).',
// //         error: true,
// //       );
// //       return;
// //     }
// //     final note = r['note'] ?? '';
// //     await _guard(
// //       c,
// //       () => s.updateLead(
// //         l,
// //         {'status': st, if (LeadStatus.isClosed(st)) 'lostReason': note},
// //         action: 'status',
// //         message:
// //             'Status: ${LeadStatus.label(l.status)} → ${LeadStatus.label(st)}${note.isEmpty ? '' : '. $note'}',
// //         notifyTitle: 'Lead update: ${l.customer}',
// //         notifyBody:
// //             'Now "${LeadStatus.label(st)}"${note.isEmpty ? '' : ' – $note'}',
// //       ),
// //       'Status updated',
// //     );
// //   }

// //   Future<void> _assign(BuildContext c, _Lead l) async {
// //     final opts = {'': 'Unassigned', for (final e in s.estimators) e: e};
// //     final r = await _form(
// //       c,
// //       'Assign lead',
// //       [
// //         if (s.estimators.isEmpty)
// //           _F(
// //             'who',
// //             'Estimator / project manager name',
// //             initial: l.assigned,
// //             required: false,
// //           )
// //         else
// //           _F('who', 'Assign to', initial: l.assigned, options: opts),
// //       ],
// //       message: s.estimators.isEmpty
// //           ? 'Tip: add your team under Promos & settings to pick from a list.'
// //           : null,
// //     );
// //     if (r == null || !c.mounted) return;
// //     final who = r['who'] ?? '';
// //     await _guard(
// //       c,
// //       () => s.updateLead(
// //         l,
// //         {'assignedToName': who},
// //         action: 'assigned',
// //         message: who.isEmpty ? 'Unassigned' : 'Assigned to $who',
// //         notifyTitle: who.isEmpty ? null : 'Lead update: ${l.customer}',
// //         notifyBody: who.isEmpty ? null : '$who is now handling this lead.',
// //       ),
// //       'Assignment saved',
// //     );
// //   }

// //   Future<void> _financials(BuildContext c, _Lead l) async {
// //     final r = await _form(c, 'Estimate & contract', [
// //       _F(
// //         'est',
// //         'Estimate amount',
// //         initial: l.estimate > 0 ? l.estimate.toStringAsFixed(2) : '',
// //         number: true,
// //         required: false,
// //       ),
// //       _F(
// //         'cv',
// //         'Approved contract value',
// //         initial: l.contract > 0 ? l.contract.toStringAsFixed(2) : '',
// //         number: true,
// //         required: false,
// //       ),
// //     ], message: 'Commission is calculated from the approved contract value.');
// //     if (r == null || !c.mounted) return;
// //     final est = double.tryParse(r['est'] ?? '') ?? 0;
// //     final cv = double.tryParse(r['cv'] ?? '') ?? 0;
// //     await _guard(
// //       c,
// //       () => s.updateLead(
// //         l,
// //         {'estimateAmount': est, 'contractValue': cv},
// //         action: 'financials',
// //         message: 'Estimate ${money(est)} • Contract value ${money(cv)}',
// //         notifyTitle: cv != l.contract && cv > 0
// //             ? 'Contract approved: ${l.customer}'
// //             : null,
// //         notifyBody: cv > 0
// //             ? 'Contract value ${money(cv, cents: false)}. Commission is tracked in your Commissions tab.'
// //             : null,
// //       ),
// //       'Saved',
// //     );
// //   }

// //   Future<void> _addPayment(BuildContext c, _Lead l) async {
// //     if (l.contract <= 0) {
// //       _toast(
// //         c,
// //         'Record the contract value before adding payments.',
// //         error: true,
// //       );
// //       return;
// //     }
// //     final r = await _form(
// //       c,
// //       'Record customer payment',
// //       [
// //         const _F('amount', 'Amount received', number: true),
// //         _F('date', 'Date received', initial: _iso(DateTime.now()), date: true),
// //         const _F('method', 'Method', options: _payMethods, initial: 'check'),
// //         const _F('note', 'Reference / note', required: false),
// //         const _F(
// //           'verified',
// //           'Payment received and verified',
// //           check: true,
// //           initial: 'true',
// //         ),
// //       ],
// //       message: 'Commission is released only from VERIFIED payments.',
// //       confirm: 'Record',
// //       color: _green,
// //     );
// //     if (r == null || !c.mounted) return;
// //     final amt = double.parse(r['amount']!);
// //     if (amt <= 0) return;
// //     await _guard(
// //       c,
// //       () => s.addPayment(
// //         l,
// //         amt,
// //         r['method']!,
// //         DateTime.parse(r['date']!),
// //         r['note'] ?? '',
// //         r['verified'] == 'true',
// //       ),
// //       'Payment recorded',
// //     );
// //   }

// //   Future<void> _note(BuildContext c, _Lead l) async {
// //     final r = await _form(c, 'Add internal note', [
// //       const _F('note', 'Note', lines: 3),
// //     ]);
// //     if (r == null || !c.mounted) return;
// //     await _guard(c, () => s.addNote(l, r['note']!), 'Note added');
// //   }

// //   @override
// //   Widget build(BuildContext context) => ListenableBuilder(
// //     listenable: s,
// //     builder: (context, _) {
// //       final l = s.lead(id);
// //       if (l == null)
// //         return const SizedBox(
// //           height: 200,
// //           child: _Empty(Icons.search_off, 'Lead not found.'),
// //         );
// //       final cm = s.comOf(l.id);

// //       final info = Column(
// //         crossAxisAlignment: CrossAxisAlignment.stretch,
// //         children: [
// //           _Card(
// //             title: 'Customer',
// //             icon: Icons.person_outline,
// //             child: Column(
// //               children: [
// //                 _KV('Phone', l.phone, onCopy: true),
// //                 _KV('Email', l.email.isEmpty ? '—' : l.email, onCopy: true),
// //                 _KV('Address', l.address, onCopy: true),
// //                 const Padding(
// //                   padding: EdgeInsets.only(top: 4),
// //                   child: Align(
// //                     alignment: Alignment.centerLeft,
// //                     child: Text(
// //                       'Long-press a value to copy',
// //                       style: TextStyle(color: Colors.white30, fontSize: 11),
// //                     ),
// //                   ),
// //                 ),
// //               ],
// //             ),
// //           ),
// //           const SizedBox(height: 12),
// //           _Card(
// //             title: 'Job',
// //             icon: Icons.handyman_outlined,
// //             child: Column(
// //               children: [
// //                 _KV('Service', l.service),
// //                 _KV('Customer budget', l.budget),
// //                 _KV('Submitted', fmtDate(l.created)),
// //                 _KV(
// //                   'Rep',
// //                   '${s.repLabel(l.repUid, l.repName)}${l.repId.isEmpty ? '' : '  (${l.repId})'}',
// //                 ),
// //                 if (l.desc.isNotEmpty) ...[
// //                   const Divider(color: Colors.white12),
// //                   Align(
// //                     alignment: Alignment.centerLeft,
// //                     child: Text(
// //                       l.desc,
// //                       style: const TextStyle(
// //                         color: Colors.white70,
// //                         height: 1.4,
// //                       ),
// //                     ),
// //                   ),
// //                 ],
// //                 if (l.s('lostReason').isNotEmpty)
// //                   _KV(
// //                     'Closed reason',
// //                     l.s('lostReason'),
// //                     color: const Color(0xFFFFB4B4),
// //                   ),
// //               ],
// //             ),
// //           ),
// //           if (l.photos.isNotEmpty) ...[
// //             const SizedBox(height: 12),
// //             _Card(
// //               title: 'Photos (${l.photos.length})',
// //               icon: Icons.photo_library_outlined,
// //               child: SizedBox(
// //                 height: 100,
// //                 child: ListView(
// //                   scrollDirection: Axis.horizontal,
// //                   children: [
// //                     for (final u in l.photos)
// //                       Padding(
// //                         padding: const EdgeInsets.only(right: 8),
// //                         child: GestureDetector(
// //                           onTap: () => showDialog(
// //                             context: context,
// //                             builder: (_) => Dialog(
// //                               backgroundColor: Colors.black,
// //                               child: InteractiveViewer(child: Image.network(u)),
// //                             ),
// //                           ),
// //                           child: ClipRRect(
// //                             borderRadius: BorderRadius.circular(12),
// //                             child: Image.network(
// //                               u,
// //                               width: 130,
// //                               height: 100,
// //                               fit: BoxFit.cover,
// //                             ),
// //                           ),
// //                         ),
// //                       ),
// //                   ],
// //                 ),
// //               ),
// //             ),
// //           ],
// //           const SizedBox(height: 12),
// //           _Card(
// //             title: 'Activity history',
// //             icon: Icons.history_rounded,
// //             trailing: TextButton.icon(
// //               onPressed: () => _note(context, l),
// //               icon: const Icon(Icons.note_add_outlined, size: 16),
// //               label: const Text('Add note'),
// //             ),
// //             child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
// //               stream: s.db
// //                   .collection('leads')
// //                   .doc(l.id)
// //                   .collection('history')
// //                   .orderBy('at', descending: true)
// //                   .snapshots(),
// //               builder: (_, snap) {
// //                 final docs = snap.data?.docs ?? [];
// //                 if (docs.isEmpty)
// //                   return const Text(
// //                     'No activity yet.',
// //                     style: TextStyle(color: Colors.white38),
// //                   );
// //                 return Column(
// //                   children: [for (final d in docs) _HistoryTile(d.data())],
// //                 );
// //               },
// //             ),
// //           ),
// //         ],
// //       );

// //       final manage = Column(
// //         crossAxisAlignment: CrossAxisAlignment.stretch,
// //         children: [
// //           _Card(
// //             title: 'Status & assignment',
// //             icon: Icons.flag_outlined,
// //             child: Column(
// //               crossAxisAlignment: CrossAxisAlignment.start,
// //               children: [
// //                 _KV(
// //                   'Status',
// //                   LeadStatus.label(l.status),
// //                   color: LeadStatus.color(l.status),
// //                 ),
// //                 _KV(
// //                   'Assigned to',
// //                   l.assigned.isEmpty ? 'Unassigned' : l.assigned,
// //                   color: l.assigned.isEmpty ? _amber : null,
// //                 ),
// //                 const SizedBox(height: 8),
// //                 Wrap(
// //                   spacing: 8,
// //                   runSpacing: 8,
// //                   children: [
// //                     _Btn(
// //                       'Update status',
// //                       Icons.sync_alt_rounded,
// //                       _accent,
// //                       () => _status(context, l),
// //                       filled: true,
// //                     ),
// //                     _Btn(
// //                       'Assign',
// //                       Icons.person_add_alt_1_outlined,
// //                       _cyan,
// //                       () => _assign(context, l),
// //                     ),
// //                   ],
// //                 ),
// //               ],
// //             ),
// //           ),
// //           const SizedBox(height: 12),
// //           _Card(
// //             title: 'Estimate & contract',
// //             icon: Icons.request_quote_outlined,
// //             trailing: TextButton(
// //               onPressed: () => _financials(context, l),
// //               child: const Text('Edit'),
// //             ),
// //             child: Column(
// //               children: [
// //                 _KV('Estimate', l.estimate > 0 ? money(l.estimate) : '—'),
// //                 _KV(
// //                   'Contract value',
// //                   l.contract > 0 ? money(l.contract) : 'Not set',
// //                   color: l.contract > 0 ? _cyan : _amber,
// //                 ),
// //                 _KV('Verified paid', money(l.paid)),
// //                 _KV(
// //                   'Balance due',
// //                   l.contract > 0
// //                       ? money(math.max(0, l.contract - l.paid))
// //                       : '—',
// //                 ),
// //               ],
// //             ),
// //           ),
// //           const SizedBox(height: 12),
// //           _Card(
// //             title: 'Customer payments',
// //             icon: Icons.account_balance_outlined,
// //             trailing: TextButton.icon(
// //               onPressed: () => _addPayment(context, l),
// //               icon: const Icon(Icons.add, size: 16),
// //               label: const Text('Add'),
// //             ),
// //             child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
// //               stream: s.db
// //                   .collection('leads')
// //                   .doc(l.id)
// //                   .collection('payments')
// //                   .orderBy('date', descending: true)
// //                   .snapshots(),
// //               builder: (_, snap) {
// //                 final docs = snap.data?.docs ?? [];
// //                 if (docs.isEmpty)
// //                   return const Text(
// //                     'No payments recorded.',
// //                     style: TextStyle(color: Colors.white38),
// //                   );
// //                 return Column(
// //                   children: [
// //                     for (final p in docs)
// //                       ListTile(
// //                         dense: true,
// //                         contentPadding: EdgeInsets.zero,
// //                         title: Text(
// //                           money(_num(p.data()['amount'])),
// //                           style: const TextStyle(
// //                             color: Colors.white,
// //                             fontWeight: FontWeight.w700,
// //                           ),
// //                         ),
// //                         subtitle: Text(
// //                           '${_ts(p.data()['date']) == null ? '' : fmtDate(_ts(p.data()['date'])!)} • ${_payMethods[p.data()['method']] ?? p.data()['method'] ?? ''}'
// //                           '${(p.data()['note'] ?? '').toString().isEmpty ? '' : ' • ${p.data()['note']}'}',
// //                           style: const TextStyle(
// //                             color: Colors.white54,
// //                             fontSize: 12,
// //                           ),
// //                         ),
// //                         trailing: p.data()['verified'] == true
// //                             ? TextButton(
// //                                 onPressed: () => _guard(
// //                                   context,
// //                                   () => s.setPaymentVerified(
// //                                     l,
// //                                     p.id,
// //                                     _num(p.data()['amount']),
// //                                     false,
// //                                   ),
// //                                   'Updated',
// //                                 ),
// //                                 child: const Row(
// //                                   mainAxisSize: MainAxisSize.min,
// //                                   children: [
// //                                     Icon(
// //                                       Icons.verified,
// //                                       color: _green,
// //                                       size: 16,
// //                                     ),
// //                                     SizedBox(width: 4),
// //                                     Text(
// //                                       'Verified',
// //                                       style: TextStyle(color: _green),
// //                                     ),
// //                                   ],
// //                                 ),
// //                               )
// //                             : FilledButton(
// //                                 style: FilledButton.styleFrom(
// //                                   backgroundColor: _amber,
// //                                   foregroundColor: Colors.black87,
// //                                   visualDensity: VisualDensity.compact,
// //                                 ),
// //                                 onPressed: () => _guard(
// //                                   context,
// //                                   () => s.setPaymentVerified(
// //                                     l,
// //                                     p.id,
// //                                     _num(p.data()['amount']),
// //                                     true,
// //                                   ),
// //                                   'Payment verified',
// //                                 ),
// //                                 child: const Text('Verify'),
// //                               ),
// //                       ),
// //                   ],
// //                 );
// //               },
// //             ),
// //           ),
// //           const SizedBox(height: 12),
// //           _Card(
// //             title: 'Rep commission',
// //             icon: Icons.percent_rounded,
// //             trailing: cm == null
// //                 ? null
// //                 : TextButton(
// //                     onPressed: () => _comHistoryDialog(context, cm.id),
// //                     child: const Text('History'),
// //                   ),
// //             child: cm == null
// //                 ? Text(
// //                     'Created automatically when the lead is won with a contract value. Rate: ${_pct(s.repRate(l.repUid))}.',
// //                     style: const TextStyle(color: Colors.white54, height: 1.4),
// //                   )
// //                 : Column(
// //                     crossAxisAlignment: CrossAxisAlignment.start,
// //                     children: [
// //                       _Pill(_comLabel(cm.status), _comColor(cm.status)),
// //                       const SizedBox(height: 8),
// //                       _KV('Rate', _pct(cm.rate)),
// //                       _KV('Total commission', money(cm.total)),
// //                       _KV('Released (verified)', money(cm.rel)),
// //                       _KV('Paid out', money(cm.paid)),
// //                       if (cm.paidAt != null)
// //                         _KV(
// //                           'Last paid',
// //                           '${fmtDate(cm.paidAt!)} • ${cm.method}',
// //                         ),
// //                       const SizedBox(height: 8),
// //                       Wrap(
// //                         spacing: 8,
// //                         runSpacing: 8,
// //                         children: [
// //                           if (cm.underReview > 0)
// //                             _Btn(
// //                               'Approve',
// //                               Icons.check_rounded,
// //                               _green,
// //                               () => _approveCom(context, s, cm),
// //                               filled: true,
// //                             ),
// //                           if (cm.ready > 0)
// //                             _Btn(
// //                               'Mark paid',
// //                               Icons.payments_outlined,
// //                               _cyan,
// //                               () => _payCom(context, s, cm),
// //                               filled: true,
// //                             ),
// //                           _Btn(
// //                             'Adjust rate',
// //                             Icons.tune_rounded,
// //                             _accent,
// //                             () => _rateCom(context, s, cm),
// //                           ),
// //                           _Btn(
// //                             cm.status == 'void' ? 'Restore' : 'Void',
// //                             Icons.block,
// //                             _red,
// //                             () => _voidCom(context, s, cm),
// //                           ),
// //                         ],
// //                       ),
// //                     ],
// //                   ),
// //           ),
// //         ],
// //       );

// //       return Column(
// //         children: [
// //           Padding(
// //             padding: const EdgeInsets.fromLTRB(20, 16, 8, 8),
// //             child: Row(
// //               children: [
// //                 Expanded(
// //                   child: Text(
// //                     l.customer,
// //                     style: const TextStyle(
// //                       color: Colors.white,
// //                       fontSize: 21,
// //                       fontWeight: FontWeight.w800,
// //                     ),
// //                   ),
// //                 ),
// //                 _Pill(LeadStatus.label(l.status), LeadStatus.color(l.status)),
// //                 IconButton(
// //                   onPressed: () => Navigator.of(context).pop(),
// //                   icon: const Icon(Icons.close, color: Colors.white70),
// //                 ),
// //               ],
// //             ),
// //           ),
// //           const Divider(color: Colors.white12, height: 1),
// //           Expanded(
// //             child: LayoutBuilder(
// //               builder: (_, b) {
// //                 final two = b.maxWidth >= 760;
// //                 return SingleChildScrollView(
// //                   padding: const EdgeInsets.all(16),
// //                   child: two
// //                       ? Row(
// //                           crossAxisAlignment: CrossAxisAlignment.start,
// //                           children: [
// //                             Expanded(child: info),
// //                             const SizedBox(width: 14),
// //                             Expanded(child: manage),
// //                           ],
// //                         )
// //                       : Column(
// //                           children: [manage, const SizedBox(height: 12), info],
// //                         ),
// //                 );
// //               },
// //             ),
// //           ),
// //         ],
// //       );
// //     },
// //   );
// // }

// // // =========================================================
// // // 2 · COMMISSIONS
// // // =========================================================
// // class _CommissionsPage extends StatefulWidget {
// //   const _CommissionsPage(this.s);
// //   final _Store s;
// //   @override
// //   State<_CommissionsPage> createState() => _CommissionsPageState();
// // }

// // class _CommissionsPageState extends State<_CommissionsPage> {
// //   String _f = 'all';
// //   String _rep = 'all';

// //   static const _filters = {
// //     'all': 'All',
// //     'pending': 'Awaiting customer',
// //     'payable': 'Needs approval',
// //     'approved': 'Approved',
// //     'partially_paid': 'Partially paid',
// //     'paid': 'Paid',
// //     'void': 'Void',
// //   };

// //   @override
// //   Widget build(BuildContext context) {
// //     final s = widget.s;
// //     final all = s.coms.where((c) => _rep == 'all' || c.repUid == _rep).toList();
// //     final list = all.where((c) => _f == 'all' || c.status == _f).toList();
// //     final active = all.where((c) => c.status != 'void');
// //     final awaiting = active.fold(0.0, (a, c) => a + c.awaiting);
// //     final review = active.fold(0.0, (a, c) => a + c.underReview);
// //     final ready = active.fold(0.0, (a, c) => a + c.ready);
// //     final paid = active.fold(0.0, (a, c) => a + c.paid);
// //     final outstanding = active.fold(0.0, (a, c) => a + c.outstanding);

// //     return Column(
// //       crossAxisAlignment: CrossAxisAlignment.start,
// //       children: [
// //         _Grid([
// //           _Kpi(
// //             'Awaiting customer payment',
// //             money(awaiting),
// //             Icons.hourglass_top_rounded,
// //             Colors.white70,
// //           ),
// //           _Kpi(
// //             'Needs your approval',
// //             money(review),
// //             Icons.fact_check_outlined,
// //             _amber,
// //           ),
// //           _Kpi(
// //             'Approved – ready to pay',
// //             money(ready),
// //             Icons.account_balance_wallet_outlined,
// //             _cyan,
// //           ),
// //           _Kpi(
// //             'Paid out',
// //             money(paid),
// //             Icons.savings_outlined,
// //             _green,
// //             sub: 'Outstanding ${money(outstanding)}',
// //           ),
// //         ]),
// //         const SizedBox(height: 12),
// //         _Card(
// //           child: Column(
// //             children: [
// //               DropdownButtonFormField<String>(
// //                 value: _rep,
// //                 isExpanded: true,
// //                 dropdownColor: _bgMid,
// //                 style: _white,
// //                 iconEnabledColor: Colors.white70,
// //                 decoration: _deco('Representative'),
// //                 items: [
// //                   const DropdownMenuItem(value: 'all', child: Text('All reps')),
// //                   for (final r in s.reps)
// //                     DropdownMenuItem(value: r.uid, child: Text(r.name)),
// //                 ],
// //                 onChanged: (v) => setState(() => _rep = v ?? 'all'),
// //               ),
// //               const SizedBox(height: 12),
// //               SingleChildScrollView(
// //                 scrollDirection: Axis.horizontal,
// //                 child: Row(
// //                   children: [
// //                     for (final e in _filters.entries)
// //                       Padding(
// //                         padding: const EdgeInsets.only(right: 8),
// //                         child: ChoiceChip(
// //                           label: Text(e.value),
// //                           selected: _f == e.key,
// //                           onSelected: (_) => setState(() => _f = e.key),
// //                           selectedColor: _accent,
// //                           backgroundColor: Colors.white.withOpacity(0.08),
// //                           labelStyle: const TextStyle(color: Colors.white),
// //                           side: BorderSide(
// //                             color: Colors.white.withOpacity(0.15),
// //                           ),
// //                         ),
// //                       ),
// //                   ],
// //                 ),
// //               ),
// //               const SizedBox(height: 12),
// //               Row(
// //                 children: [
// //                   Expanded(
// //                     child: Text(
// //                       '${list.length} commission${list.length == 1 ? '' : 's'}',
// //                       style: const TextStyle(color: Colors.white60),
// //                     ),
// //                   ),
// //                   _Btn(
// //                     'Export CSV',
// //                     Icons.download_rounded,
// //                     _accent,
// //                     list.isEmpty
// //                         ? null
// //                         : () {
// //                             _export(
// //                               context,
// //                               'commissions_${_iso(DateTime.now())}',
// //                               [
// //                                 [
// //                                   'Lead ID',
// //                                   'Rep',
// //                                   'Customer',
// //                                   'Service',
// //                                   'Contract value',
// //                                   'Rate',
// //                                   'Total commission',
// //                                   'Released',
// //                                   'Paid out',
// //                                   'Outstanding',
// //                                   'Status',
// //                                   'Last paid',
// //                                   'Method',
// //                                 ],
// //                                 for (final c in list)
// //                                   [
// //                                     c.id,
// //                                     s.repLabel(c.repUid, ''),
// //                                     c.customer,
// //                                     c.service,
// //                                     c.cv,
// //                                     _pct(c.rate),
// //                                     c.total,
// //                                     c.rel,
// //                                     c.paid,
// //                                     c.outstanding,
// //                                     _comLabel(c.status),
// //                                     c.paidAt == null ? '' : fmtDate(c.paidAt!),
// //                                     c.method,
// //                                   ],
// //                               ],
// //                             );
// //                           },
// //                   ),
// //                 ],
// //               ),
// //             ],
// //           ),
// //         ),
// //         const SizedBox(height: 12),
// //         if (list.isEmpty)
// //           const _Card(
// //             child: _Empty(
// //               Icons.payments_outlined,
// //               'No commissions here yet. They appear automatically when a lead is won with a contract value.',
// //             ),
// //           )
// //         else
// //           _Grid([for (final c in list) _ComCard(s, c)], minW: 380),
// //       ],
// //     );
// //   }
// // }

// // class _ComCard extends StatelessWidget {
// //   const _ComCard(this.s, this.c);
// //   final _Store s;
// //   final _Com c;
// //   @override
// //   Widget build(BuildContext context) => _Card(
// //     child: Column(
// //       crossAxisAlignment: CrossAxisAlignment.start,
// //       children: [
// //         Row(
// //           children: [
// //             Expanded(
// //               child: Column(
// //                 crossAxisAlignment: CrossAxisAlignment.start,
// //                 children: [
// //                   Text(
// //                     s.repLabel(c.repUid, 'Rep'),
// //                     style: const TextStyle(
// //                       color: Colors.white,
// //                       fontWeight: FontWeight.w800,
// //                       fontSize: 15.5,
// //                     ),
// //                   ),
// //                   Text(
// //                     '${c.customer} • ${c.service}',
// //                     style: const TextStyle(
// //                       color: Colors.white54,
// //                       fontSize: 12.5,
// //                     ),
// //                   ),
// //                 ],
// //               ),
// //             ),
// //             _Pill(_comLabel(c.status), _comColor(c.status)),
// //           ],
// //         ),
// //         const Divider(color: Colors.white12, height: 22),
// //         _KV('Contract value', money(c.cv)),
// //         _KV('Rate', _pct(c.rate)),
// //         _KV('Total commission', money(c.total)),
// //         _KV('Released (verified)', money(c.rel)),
// //         _KV('Paid out', money(c.paid)),
// //         if (c.paidAt != null)
// //           _KV('Last paid', '${fmtDate(c.paidAt!)} • ${c.method}'),
// //         const SizedBox(height: 10),
// //         Wrap(
// //           spacing: 8,
// //           runSpacing: 8,
// //           children: [
// //             if (c.underReview > 0)
// //               _Btn(
// //                 'Approve',
// //                 Icons.check_rounded,
// //                 _green,
// //                 () => _approveCom(context, s, c),
// //                 filled: true,
// //               ),
// //             if (c.ready > 0)
// //               _Btn(
// //                 'Mark paid',
// //                 Icons.payments_outlined,
// //                 _cyan,
// //                 () => _payCom(context, s, c),
// //                 filled: true,
// //               ),
// //             _Btn(
// //               'Rate',
// //               Icons.tune_rounded,
// //               _accent,
// //               () => _rateCom(context, s, c),
// //             ),
// //             _Btn(
// //               'History',
// //               Icons.history_rounded,
// //               Colors.white70,
// //               () => _comHistoryDialog(context, c.id),
// //             ),
// //             _Btn(
// //               'Lead',
// //               Icons.open_in_new_rounded,
// //               Colors.white70,
// //               () => _openLead(context, s, c.id),
// //             ),
// //             _Btn(
// //               c.status == 'void' ? 'Restore' : 'Void',
// //               Icons.block,
// //               _red,
// //               () => _voidCom(context, s, c),
// //             ),
// //           ],
// //         ),
// //       ],
// //     ),
// //   );
// // }

// // // =========================================================
// // // 4 · REPORTS
// // // =========================================================
// // class _ReportsPage extends StatefulWidget {
// //   const _ReportsPage(this.s);
// //   final _Store s;
// //   @override
// //   State<_ReportsPage> createState() => _ReportsPageState();
// // }

// // class _Agg {
// //   int leads = 0, won = 0, completed = 0, lost = 0;
// //   double value = 0, collected = 0, commission = 0, commissionPaid = 0;
// //   double get conv => leads == 0 ? 0 : won / leads * 100;
// // }

// // class _ReportsPageState extends State<_ReportsPage> {
// //   bool _annual = false;
// //   int _year = DateTime.now().year;
// //   int _month = DateTime.now().month;

// //   _Agg _sum(Iterable<_Lead> ls, _Store s) {
// //     final a = _Agg();
// //     for (final l in ls) {
// //       a.leads++;
// //       if (LeadStatus.isWon(l.status)) {
// //         a.won++;
// //         a.value += l.contract;
// //       }
// //       if (l.status == LeadStatus.completed) a.completed++;
// //       if (LeadStatus.isClosed(l.status)) a.lost++;
// //       a.collected += l.paid;
// //       final c = s.comOf(l.id);
// //       if (c != null && c.status != 'void') {
// //         a.commission += c.total;
// //         a.commissionPaid += c.paid;
// //       }
// //     }
// //     return a;
// //   }

// //   @override
// //   Widget build(BuildContext context) {
// //     final s = widget.s;
// //     final years = {
// //       DateTime.now().year,
// //       ...s.leads.map((l) => l.created.year),
// //     }.toList()..sort((a, b) => b.compareTo(a));
// //     if (!years.contains(_year)) _year = years.first;
// //     final period = s.leads
// //         .where(
// //           (l) =>
// //               l.created.year == _year && (_annual || l.created.month == _month),
// //         )
// //         .toList();
// //     final t = _sum(period, s);
// //     final label = _annual
// //         ? '$_year'
// //         : '${monthName(DateTime(_year, _month))} $_year';

// //     final byRep = <String, List<_Lead>>{};
// //     final bySvc = <String, List<_Lead>>{};
// //     for (final l in period) {
// //       byRep.putIfAbsent(l.repUid, () => []).add(l);
// //       bySvc.putIfAbsent(l.service, () => []).add(l);
// //     }
// //     final repRows =
// //         byRep.entries.map((e) => MapEntry(e.key, _sum(e.value, s))).toList()
// //           ..sort((a, b) => b.value.value.compareTo(a.value.value));
// //     final svcRows =
// //         bySvc.entries.map((e) => MapEntry(e.key, _sum(e.value, s))).toList()
// //           ..sort((a, b) => b.value.value.compareTo(a.value.value));
// //     final monthRows = _annual
// //         ? [
// //             for (var m = 1; m <= 12; m++)
// //               MapEntry(m, _sum(period.where((l) => l.created.month == m), s)),
// //           ]
// //         : <MapEntry<int, _Agg>>[];

// //     List<DataRow> rows<K>(
// //       List<MapEntry<K, _Agg>> list,
// //       String Function(K) name,
// //     ) => [
// //       for (final e in list)
// //         DataRow(
// //           cells: [
// //             DataCell(Text(name(e.key), style: _white)),
// //             DataCell(Text('${e.value.leads}', style: _white)),
// //             DataCell(Text('${e.value.won}', style: _white)),
// //             DataCell(
// //               Text('${e.value.conv.toStringAsFixed(0)}%', style: _white),
// //             ),
// //             DataCell(
// //               Text(
// //                 money(e.value.value, cents: false),
// //                 style: const TextStyle(color: _cyan),
// //               ),
// //             ),
// //             DataCell(
// //               Text(money(e.value.collected, cents: false), style: _white),
// //             ),
// //             DataCell(Text(money(e.value.commission), style: _white)),
// //             DataCell(
// //               Text(
// //                 money(e.value.commissionPaid),
// //                 style: const TextStyle(color: _green),
// //               ),
// //             ),
// //           ],
// //         ),
// //     ];

// //     Widget table(String first, List<DataRow> r) => SingleChildScrollView(
// //       scrollDirection: Axis.horizontal,
// //       child: DataTable(
// //         headingTextStyle: const TextStyle(
// //           color: Colors.white54,
// //           fontWeight: FontWeight.w700,
// //           fontSize: 12,
// //         ),
// //         dividerThickness: 0.4,
// //         columns: [
// //           DataColumn(label: Text(first)),
// //           const DataColumn(label: Text('Leads'), numeric: true),
// //           const DataColumn(label: Text('Won'), numeric: true),
// //           const DataColumn(label: Text('Conv.'), numeric: true),
// //           const DataColumn(label: Text('Contract value'), numeric: true),
// //           const DataColumn(label: Text('Collected'), numeric: true),
// //           const DataColumn(label: Text('Commission'), numeric: true),
// //           const DataColumn(label: Text('Paid out'), numeric: true),
// //         ],
// //         rows: r,
// //       ),
// //     );

// //     void exportReport() {
// //       final out = <List<dynamic>>[
// //         ['Sales report', label],
// //         ['Basis', 'Leads grouped by submission date'],
// //         [],
// //         [
// //           'Leads',
// //           'Won',
// //           'Completed',
// //           'Lost / rejected',
// //           'Conversion %',
// //           'Contract value',
// //           'Customer paid (verified)',
// //           'Commission total',
// //           'Commission paid',
// //         ],
// //         [
// //           t.leads,
// //           t.won,
// //           t.completed,
// //           t.lost,
// //           t.conv.toStringAsFixed(1),
// //           t.value,
// //           t.collected,
// //           t.commission,
// //           t.commissionPaid,
// //         ],
// //         [],
// //         ['By representative'],
// //         [
// //           'Rep',
// //           'Leads',
// //           'Won',
// //           'Conversion %',
// //           'Contract value',
// //           'Collected',
// //           'Commission',
// //           'Paid out',
// //         ],
// //         for (final e in repRows)
// //           [
// //             s.repLabel(e.key, 'Unknown'),
// //             e.value.leads,
// //             e.value.won,
// //             e.value.conv.toStringAsFixed(1),
// //             e.value.value,
// //             e.value.collected,
// //             e.value.commission,
// //             e.value.commissionPaid,
// //           ],
// //         [],
// //         ['By service'],
// //         [
// //           'Service',
// //           'Leads',
// //           'Won',
// //           'Conversion %',
// //           'Contract value',
// //           'Collected',
// //           'Commission',
// //           'Paid out',
// //         ],
// //         for (final e in svcRows)
// //           [
// //             e.key,
// //             e.value.leads,
// //             e.value.won,
// //             e.value.conv.toStringAsFixed(1),
// //             e.value.value,
// //             e.value.collected,
// //             e.value.commission,
// //             e.value.commissionPaid,
// //           ],
// //         if (_annual) ...[
// //           [],
// //           ['By month'],
// //           [
// //             'Month',
// //             'Leads',
// //             'Won',
// //             'Conversion %',
// //             'Contract value',
// //             'Collected',
// //             'Commission',
// //             'Paid out',
// //           ],
// //           for (final e in monthRows)
// //             [
// //               monthName(DateTime(_year, e.key)),
// //               e.value.leads,
// //               e.value.won,
// //               e.value.conv.toStringAsFixed(1),
// //               e.value.value,
// //               e.value.collected,
// //               e.value.commission,
// //               e.value.commissionPaid,
// //             ],
// //         ],
// //       ];
// //       _export(
// //         context,
// //         'sales_report_${_annual ? '$_year' : '$_year-${_month.toString().padLeft(2, '0')}'}',
// //         out,
// //       );
// //     }

// //     return Column(
// //       crossAxisAlignment: CrossAxisAlignment.start,
// //       children: [
// //         _Card(
// //           child: Column(
// //             crossAxisAlignment: CrossAxisAlignment.start,
// //             children: [
// //               Wrap(
// //                 spacing: 10,
// //                 runSpacing: 10,
// //                 crossAxisAlignment: WrapCrossAlignment.center,
// //                 children: [
// //                   SegmentedButton<bool>(
// //                     segments: const [
// //                       ButtonSegment(value: false, label: Text('Monthly')),
// //                       ButtonSegment(value: true, label: Text('Annual')),
// //                     ],
// //                     selected: {_annual},
// //                     onSelectionChanged: (v) =>
// //                         setState(() => _annual = v.first),
// //                   ),
// //                   SizedBox(
// //                     width: 120,
// //                     child: DropdownButtonFormField<int>(
// //                       value: _year,
// //                       dropdownColor: _bgMid,
// //                       style: _white,
// //                       decoration: _deco('Year'),
// //                       items: [
// //                         for (final y in years)
// //                           DropdownMenuItem(value: y, child: Text('$y')),
// //                       ],
// //                       onChanged: (v) => setState(() => _year = v ?? _year),
// //                     ),
// //                   ),
// //                   if (!_annual)
// //                     SizedBox(
// //                       width: 140,
// //                       child: DropdownButtonFormField<int>(
// //                         value: _month,
// //                         dropdownColor: _bgMid,
// //                         style: _white,
// //                         decoration: _deco('Month'),
// //                         items: [
// //                           for (var m = 1; m <= 12; m++)
// //                             DropdownMenuItem(
// //                               value: m,
// //                               child: Text(monthName(DateTime(2000, m))),
// //                             ),
// //                         ],
// //                         onChanged: (v) => setState(() => _month = v ?? _month),
// //                       ),
// //                     ),
// //                   _Btn(
// //                     'Export report CSV',
// //                     Icons.download_rounded,
// //                     _accent,
// //                     exportReport,
// //                     filled: true,
// //                   ),
// //                   _Btn(
// //                     'Export leads CSV',
// //                     Icons.table_view_rounded,
// //                     _cyan,
// //                     period.isEmpty
// //                         ? null
// //                         : () => _export(
// //                             context,
// //                             'leads_$label'.replaceAll(' ', '_'),
// //                             _leadRows(s, period),
// //                           ),
// //                   ),
// //                 ],
// //               ),
// //               const SizedBox(height: 8),
// //               Text(
// //                 'Leads are grouped by submission date. CSV files open directly in Excel.',
// //                 style: TextStyle(
// //                   color: Colors.white.withOpacity(0.45),
// //                   fontSize: 12,
// //                 ),
// //               ),
// //             ],
// //           ),
// //         ),
// //         _Title('Summary · $label'),
// //         _Grid([
// //           _Kpi(
// //             'Leads submitted',
// //             '${t.leads}',
// //             Icons.assignment_outlined,
// //             _accent,
// //           ),
// //           _Kpi(
// //             'Jobs won',
// //             '${t.won}',
// //             Icons.emoji_events_outlined,
// //             _cyan,
// //             sub: '${t.conv.toStringAsFixed(0)}% conversion',
// //           ),
// //           _Kpi(
// //             'Completed',
// //             '${t.completed}',
// //             Icons.verified_outlined,
// //             _green,
// //             sub: '${t.lost} lost / rejected',
// //           ),
// //           _Kpi(
// //             'Contract value',
// //             money(t.value, cents: false),
// //             Icons.handshake_outlined,
// //             _amber,
// //           ),
// //           _Kpi(
// //             'Customer payments',
// //             money(t.collected, cents: false),
// //             Icons.account_balance_outlined,
// //             _cyan,
// //           ),
// //           _Kpi(
// //             'Commission total',
// //             money(t.commission),
// //             Icons.percent_rounded,
// //             _accent2,
// //           ),
// //           _Kpi(
// //             'Commission paid',
// //             money(t.commissionPaid),
// //             Icons.savings_outlined,
// //             _green,
// //           ),
// //           _Kpi(
// //             'Commission outstanding',
// //             money(math.max(0, t.commission - t.commissionPaid)),
// //             Icons.pending_actions_outlined,
// //             _orange,
// //           ),
// //         ]),
// //         if (_annual) ...[
// //           const _Title('Month by month'),
// //           _Card(
// //             child: table(
// //               'Month',
// //               rows<int>(monthRows, (m) => monthName(DateTime(_year, m))),
// //             ),
// //           ),
// //         ],
// //         const _Title('By representative'),
// //         _Card(
// //           child: repRows.isEmpty
// //               ? const _Empty(
// //                   Icons.groups_2_outlined,
// //                   'No leads in this period.',
// //                 )
// //               : table(
// //                   'Representative',
// //                   rows<String>(repRows, (u) => s.repLabel(u, 'Unknown rep')),
// //                 ),
// //         ),
// //         const _Title('By service'),
// //         _Card(
// //           child: svcRows.isEmpty
// //               ? const _Empty(
// //                   Icons.handyman_outlined,
// //                   'No leads in this period.',
// //                 )
// //               : table('Service', rows<String>(svcRows, (x) => x)),
// //         ),
// //       ],
// //     );
// //   }
// // }

// // // =========================================================
// // // 5 · PROMOS & SETTINGS
// // // =========================================================
// // class _SettingsPage extends StatelessWidget {
// //   const _SettingsPage(this.s);
// //   final _Store s;

// //   Future<void> _rate(BuildContext c) async {
// //     final r = await _form(
// //       c,
// //       'Default commission rate',
// //       [
// //         _F(
// //           'rate',
// //           'Rate',
// //           initial: (s.defaultRate * 100).toStringAsFixed(
// //             s.defaultRate * 100 % 1 == 0 ? 0 : 1,
// //           ),
// //           number: true,
// //           suffix: '%',
// //         ),
// //       ],
// //       message:
// //           'Used for reps without a custom rate. Existing commissions keep their own rate.',
// //     );
// //     if (r == null || !c.mounted) return;
// //     final v = double.parse(r['rate']!);
// //     if (v > 100) {
// //       _toast(c, 'Rate must be 0–100', error: true);
// //       return;
// //     }
// //     await _guard(c, () => s.saveDefaultRate(v / 100), 'Default rate saved');
// //   }

// //   Future<void> _addMember(BuildContext c) async {
// //     final r = await _form(c, 'Add estimator / project manager', [
// //       const _F('name', 'Full name'),
// //     ], confirm: 'Add');
// //     if (r == null || !c.mounted) return;
// //     final n = r['name']!;
// //     if (s.estimators.contains(n)) return;
// //     await _guard(c, () => s.saveEstimators([...s.estimators, n]), 'Added');
// //   }

// //   Future<void> _promo(BuildContext c) async {
// //     final r = await _form(
// //       c,
// //       'New promotion',
// //       [
// //         const _F('title', 'Title'),
// //         const _F('body', 'Message', lines: 4),
// //         const _F(
// //           'notify',
// //           'Also send as a notification to all approved reps',
// //           check: true,
// //           initial: 'true',
// //         ),
// //       ],
// //       confirm: 'Publish',
// //       color: _green,
// //     );
// //     if (r == null || !c.mounted) return;
// //     await _guard(
// //       c,
// //       () => s.createPromo(r['title']!, r['body']!, r['notify'] == 'true'),
// //       'Promotion published',
// //     );
// //   }

// //   @override
// //   Widget build(BuildContext context) {
// //     final team = _Card(
// //       title: 'Estimators & project managers',
// //       icon: Icons.engineering_outlined,
// //       trailing: TextButton.icon(
// //         onPressed: () => _addMember(context),
// //         icon: const Icon(Icons.add, size: 16),
// //         label: const Text('Add'),
// //       ),
// //       child: s.estimators.isEmpty
// //           ? const Text(
// //               'No team members yet. Add people so you can assign leads to them.',
// //               style: TextStyle(color: Colors.white54, height: 1.4),
// //             )
// //           : Wrap(
// //               spacing: 8,
// //               runSpacing: 8,
// //               children: [
// //                 for (final e in s.estimators)
// //                   InputChip(
// //                     label: Text(e),
// //                     labelStyle: _white,
// //                     backgroundColor: Colors.white.withOpacity(0.08),
// //                     side: BorderSide(color: Colors.white.withOpacity(0.15)),
// //                     deleteIconColor: Colors.white70,
// //                     onDeleted: () => _guard(
// //                       context,
// //                       () => s.saveEstimators(
// //                         s.estimators.where((x) => x != e).toList(),
// //                       ),
// //                       'Removed',
// //                     ),
// //                   ),
// //               ],
// //             ),
// //     );
// //     final rate = _Card(
// //       title: 'Commission defaults',
// //       icon: Icons.percent_rounded,
// //       trailing: TextButton(
// //         onPressed: () => _rate(context),
// //         child: const Text('Edit'),
// //       ),
// //       child: Row(
// //         crossAxisAlignment: CrossAxisAlignment.end,
// //         children: [
// //           Text(
// //             _pct(s.defaultRate),
// //             style: const TextStyle(
// //               color: Colors.white,
// //               fontSize: 34,
// //               fontWeight: FontWeight.w800,
// //             ),
// //           ),
// //           const SizedBox(width: 12),
// //           const Expanded(
// //             child: Padding(
// //               padding: EdgeInsets.only(bottom: 6),
// //               child: Text(
// //                 'of the approved contract value, released as the customer\'s verified payments come in. Individual rates are set per rep.',
// //                 style: TextStyle(
// //                   color: Colors.white54,
// //                   fontSize: 12.5,
// //                   height: 1.4,
// //                 ),
// //               ),
// //             ),
// //           ),
// //         ],
// //       ),
// //     );
// //     final promos = _Card(
// //       title: 'Promotions',
// //       icon: Icons.campaign_outlined,
// //       trailing: TextButton.icon(
// //         onPressed: () => _promo(context),
// //         icon: const Icon(Icons.add, size: 16),
// //         label: const Text('New'),
// //       ),
// //       child: s.promos.isEmpty
// //           ? const Text(
// //               'No promotions yet. Published promos appear in every rep\'s portal.',
// //               style: TextStyle(color: Colors.white54, height: 1.4),
// //             )
// //           : Column(
// //               children: [
// //                 for (final p in s.promos)
// //                   ListTile(
// //                     contentPadding: EdgeInsets.zero,
// //                     title: Text(
// //                       '${p['title'] ?? ''}',
// //                       style: const TextStyle(
// //                         color: Colors.white,
// //                         fontWeight: FontWeight.w700,
// //                       ),
// //                     ),
// //                     subtitle: Text(
// //                       '${p['body'] ?? ''}',
// //                       maxLines: 3,
// //                       overflow: TextOverflow.ellipsis,
// //                       style: const TextStyle(color: Colors.white60),
// //                     ),
// //                     trailing: Row(
// //                       mainAxisSize: MainAxisSize.min,
// //                       children: [
// //                         Switch(
// //                           value: p['active'] == true,
// //                           activeColor: _green,
// //                           onChanged: (v) => _guard(
// //                             context,
// //                             () => s.db.collection('promos').doc(p['id']).update(
// //                               {'active': v},
// //                             ),
// //                             v ? 'Promo is live' : 'Promo hidden',
// //                           ),
// //                         ),
// //                         IconButton(
// //                           icon: const Icon(Icons.delete_outline, color: _red),
// //                           onPressed: () async {
// //                             if (await _confirm(
// //                                   context,
// //                                   'Delete promotion',
// //                                   'Remove "${p['title']}"?',
// //                                   color: _red,
// //                                   ok: 'Delete',
// //                                 ) &&
// //                                 context.mounted) {
// //                               await _guard(
// //                                 context,
// //                                 () => s.db
// //                                     .collection('promos')
// //                                     .doc(p['id'])
// //                                     .delete(),
// //                                 'Deleted',
// //                               );
// //                             }
// //                           },
// //                         ),
// //                       ],
// //                     ),
// //                   ),
// //               ],
// //             ),
// //     );
// //     return LayoutBuilder(
// //       builder: (_, b) {
// //         final two = b.maxWidth >= 860;
// //         return two
// //             ? Row(
// //                 crossAxisAlignment: CrossAxisAlignment.start,
// //                 children: [
// //                   Expanded(
// //                     child: Column(
// //                       children: [rate, const SizedBox(height: 12), team],
// //                     ),
// //                   ),
// //                   const SizedBox(width: 12),
// //                   Expanded(child: promos),
// //                 ],
// //               )
// //             : Column(
// //                 children: [
// //                   rate,
// //                   const SizedBox(height: 12),
// //                   team,
// //                   const SizedBox(height: 12),
// //                   promos,
// //                 ],
// //               );
// //       },
// //     );
// //   }
// // }
