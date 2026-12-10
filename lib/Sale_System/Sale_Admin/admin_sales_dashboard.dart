// Save as: lib/Admin/pages/sales/admin_sales_dashboard.dart
//
// Admin Dashboard for the Sales Representative system (split into files).
//  • Overview        – screens/overview_page.dart
//  • Leads           – screens/leads_page.dart + screens/lead_detail.dart
//  • Commissions     – screens/commissions_page.dart
//  • Representatives – embeds your RepManagementPage (approve/reject/rates)
//  • Reports         – screens/reports_page.dart
//  • Promos & settings – screens/settings_page.dart
//
// All files below are `part` files of this library, so the private (_Name)
// classes keep working exactly as before – no renaming needed.
//
// pubspec.yaml:   file_saver: ^0.2.14
// Usage:          Get.to(() => const AdminSalesDashboard());
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:admin_twinhandymans_llc/Sale_System/Sale_Portal/Sale_model.dart';
import 'package:admin_twinhandymans_llc/Sale_System/admin_approval.dart'
    show kDefaultCommissionRate, RepManagementPage;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_saver/file_saver.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

// ── core ────────────────────────────────────────────────────────────────────
part 'core/sales_theme.dart';
part 'core/sales_helpers.dart';
part 'core/sales_models.dart';
part 'core/sales_store.dart';
part 'core/sales_forms.dart';
part 'core/sales_commission_actions.dart';

// ── shared widgets ──────────────────────────────────────────────────────────
part 'widgets/sales_widgets.dart';
part 'widgets/sales_sidebar.dart';

// ── screens ─────────────────────────────────────────────────────────────────
part 'screens/overview_page.dart';
part 'screens/leads_page.dart';
part 'screens/lead_detail.dart';
part 'screens/commissions_page.dart';
part 'screens/reports_page.dart';
part 'screens/settings_page.dart';

// =========================================================
// ROOT
// =========================================================
const _sections = <(IconData, String)>[
  (Icons.space_dashboard_outlined, 'Overview'),
  (Icons.assignment_outlined, 'Leads'),
  (Icons.payments_outlined, 'Commissions'),
  (Icons.groups_2_outlined, 'Representatives'),
  (Icons.bar_chart_rounded, 'Reports'),
  (Icons.tune_rounded, 'Promos & settings'),
];

class AdminSalesDashboard extends StatefulWidget {
  const AdminSalesDashboard({super.key});
  @override
  State<AdminSalesDashboard> createState() => _AdminSalesDashboardState();
}

class _AdminSalesDashboardState extends State<AdminSalesDashboard> {
  final _store = _Store();
  int _sec = 0;
  late final Future<bool> _isAdmin = _checkAdmin();

  @override
  void initState() {
    super.initState();
    _store.start();
  }

  @override
  void dispose() {
    _store.dispose();
    super.dispose();
  }

  Future<bool> _checkAdmin() async {
    final u = FirebaseAuth.instance.currentUser;
    if (u == null) return false;
    final s = await FirebaseFirestore.instance
        .collection('users')
        .doc(u.uid)
        .get();
    final role = ((s.data()?['role'] as String?) ?? '').toLowerCase();
    return role == 'admin' || role == 'owner';
  }

  void _go(int i) => setState(() => _sec = i);

  Widget _page() {
    switch (_sec) {
      case 1:
        return _LeadsPage(_store);
      case 2:
        return _CommissionsPage(_store);
      case 4:
        return _ReportsPage(_store);
      case 5:
        return _SettingsPage(_store);
      default:
        return _OverviewPage(_store, _go);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _isAdmin,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Scaffold(
            backgroundColor: _bg,
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snap.data != true) {
          return const Scaffold(
            backgroundColor: _bg,
            body: _Empty(
              Icons.lock_outline,
              'No access. Only the owner or an admin can open this dashboard.',
            ),
          );
        }
        final w = MediaQuery.of(context).size.width;
        final wide = w >= 1000;
        return Scaffold(
          backgroundColor: _bg,
          drawer: wide
              ? null
              : Drawer(
                  backgroundColor: _bgMid,
                  child: SafeArea(
                    child: _Sidebar(_sec, (i) {
                      Navigator.of(context).pop();
                      _go(i);
                    }, _store),
                  ),
                ),
          appBar: AppBar(
            backgroundColor: _bgMid,
            foregroundColor: Colors.white,
            elevation: 0,
            automaticallyImplyLeading: !wide,
            title: Text(
              _sections[_sec].$2,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          body: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [_bg, _bgMid, _bgEnd],
              ),
            ),
            child: Row(
              children: [
                if (wide)
                  SizedBox(width: 250, child: _Sidebar(_sec, _go, _store)),
                Expanded(
                  child: ListenableBuilder(
                    listenable: _store,
                    builder: (context, _) {
                      if (_store.error != null) {
                        return _Empty(
                          Icons.error_outline,
                          'Could not load data:\n${_store.error}',
                        );
                      }
                      if (!_store.loaded) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (_sec == 3) {
                        // The rep page manages its own scrolling / split view.
                        return const RepManagementPage(embedded: true);
                      }
                      return SingleChildScrollView(
                        key: ValueKey(_sec),
                        padding: EdgeInsets.all(w < 600 ? 12 : 24),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 1240),
                            child: _page(),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
