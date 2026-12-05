import 'dart:ui';
import 'package:admin_twinhandymans_llc/Sale_System/Sale_Admin/admin_sales_dashboard.dart';
import 'package:admin_twinhandymans_llc/Sale_System/admin_approval.dart';
import 'package:admin_twinhandymans_llc/Sale_System/Sale_Admin/Admin_Leads.dart';
import 'package:flutter/material.dart';

// TODO: import your existing screens
// import 'rep_management_page.dart';      // RepManagementPage
// import 'admin_sales_dashboard.dart';    // AdminSalesDashboard
// import 'commission_page.dart';          // CommissionPage

// ---------- Palette ----------
const _ink = Color(0xFF0B1220);
const _teal = Color(0xFF2DD4BF);
const _violet = Color(0xFF8B5CF6);
const _sky = Color(0xFF38BDF8);
const _amber = Color(0xFFF59E0B);
const _rose = Color(0xFFF43F5E);

// ---------- Smooth fade + slide page transition ----------
Route<T> _portalRoute<T>(Widget screen) => PageRouteBuilder<T>(
  transitionDuration: const Duration(milliseconds: 450),
  reverseTransitionDuration: const Duration(milliseconds: 350),
  pageBuilder: (_, __, ___) => screen,
  transitionsBuilder: (_, anim, __, child) {
    final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.04),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  },
);

// ---------- Reusable glass container ----------
class Glass extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final double radius;
  final double opacity;
  final Color? glow;
  final double glowStrength;
  const Glass({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.radius = 24,
    this.opacity = 0.08,
    this.glow,
    this.glowStrength = 0.22,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: (glow ?? Colors.black).withOpacity(
              glow == null ? 0.25 : glowStrength,
            ),
            blurRadius: 40,
            offset: const Offset(0, 20),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withOpacity(opacity + 0.06),
                  Colors.white.withOpacity(opacity),
                ],
              ),
              border: Border.all(
                color: Colors.white.withOpacity(0.16),
                width: 1,
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

// =====================================================================
// Sales Team Dashboard: second-level screen with three modules
// =====================================================================
class SalesTeamDashboardPage extends StatelessWidget {
  const SalesTeamDashboardPage({super.key});

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(_portalRoute(screen));
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    final wide = w >= 1000;

    final accounts = _Entrance(
      duration: const Duration(milliseconds: 700),
      child: PortalTile(
        index: '01',
        height: 380,
        accent: _sky,
        icon: Icons.manage_accounts_rounded,
        title: 'Account Management',
        subtitle:
            'Manage sales representative accounts and track their activity.',
        tags: const ['Accounts', 'Activity', 'Notes'],
        onTap: () => _open(context, const RepManagementPage()),
      ),
    );

    final sales = _Entrance(
      duration: const Duration(milliseconds: 900),
      child: PortalTile(
        index: '02',
        height: 380,
        accent: _amber,
        icon: Icons.insights_rounded,
        title: 'Sales Dashboard',
        subtitle: 'Review leads, pipeline and overall sales performance.',
        tags: const ['Leads', 'Pipeline', 'Performance'],
        onTap: () => _open(context, const AdminSalesDashboard()),
      ),
    );

    final commission = _Entrance(
      duration: const Duration(milliseconds: 1100),
      child: PortalTile(
        index: '03',
        height: 380,
        accent: _rose,
        icon: Icons.payments_rounded,
        title: 'Commission',
        subtitle: 'Track earnings, payouts and commission rates.',
        tags: const ['Earnings', 'Payouts', 'Rates'],
        // TODO: replace with your commission screen
        onTap: () => _open(context, const RepManagementPage()),
      ),
    );

    return Scaffold(
      backgroundColor: _ink,
      body: Stack(
        children: [
          const _Backdrop(),
          SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: w >= 800 ? 40 : 16,
                vertical: 24,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1200),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _SubTopBar(title: 'Sales Team Dashboard'),
                      const SizedBox(height: 44),
                      Text(
                        'SALES TEAM',
                        style: TextStyle(
                          fontSize: 12,
                          letterSpacing: 3,
                          fontWeight: FontWeight.w600,
                          color: _violet.withOpacity(0.95),
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Sales Team Dashboard',
                        style: TextStyle(
                          fontSize: 38,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -1,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Choose a module to continue.',
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.white.withOpacity(0.6),
                        ),
                      ),
                      const SizedBox(height: 32),
                      wide
                          ? Row(
                              children: [
                                Expanded(child: accounts),
                                const SizedBox(width: 24),
                                Expanded(child: sales),
                                const SizedBox(width: 24),
                                Expanded(child: commission),
                              ],
                            )
                          : Column(
                              children: [
                                accounts,
                                const SizedBox(height: 20),
                                sales,
                                const SizedBox(height: 20),
                                commission,
                              ],
                            ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------- Entrance animation (fade + rise) ----------
class _Entrance extends StatelessWidget {
  final Widget child;
  final Duration duration;
  const _Entrance({required this.child, required this.duration});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (_, t, c) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, 30 * (1 - t)), child: c),
      ),
      child: child,
    );
  }
}

// ---------- Full-card tappable portal tile ----------
class PortalTile extends StatefulWidget {
  final String index;
  final Color accent;
  final IconData icon;
  final String title, subtitle;
  final List<String> tags;
  final VoidCallback onTap;
  final double height;

  const PortalTile({
    super.key,
    required this.index,
    required this.accent,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.tags,
    required this.onTap,
    this.height = 320,
  });

  @override
  State<PortalTile> createState() => _PortalTileState();
}

class _PortalTileState extends State<PortalTile> {
  bool _hover = false;
  bool _pressed = false;
  static const _radius = 28.0;
  static const _anim = Duration(milliseconds: 220);

  @override
  Widget build(BuildContext context) {
    final a = widget.accent;
    return Semantics(
      button: true,
      label: 'Open ${widget.title}',
      child: AnimatedScale(
        scale: _pressed ? 0.97 : (_hover ? 1.025 : 1.0),
        duration: _anim,
        curve: Curves.easeOut,
        child: Glass(
          glow: a,
          glowStrength: _hover ? 0.4 : 0.2,
          radius: _radius,
          padding: EdgeInsets.zero,
          child: SizedBox(
            height: widget.height,
            child: Stack(
              children: [
                // Hover tint
                Positioned.fill(
                  child: IgnorePointer(
                    child: AnimatedOpacity(
                      opacity: _hover ? 1 : 0,
                      duration: _anim,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [a.withOpacity(0.20), Colors.transparent],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                // Large decorative icon that drifts on hover
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.easeOutCubic,
                  right: _hover ? -10 : -40,
                  bottom: _hover ? -10 : -40,
                  child: IgnorePointer(
                    child: Icon(
                      widget.icon,
                      size: 240,
                      color: a.withOpacity(_hover ? 0.16 : 0.09),
                    ),
                  ),
                ),

                // Content
                Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          AnimatedScale(
                            scale: _hover ? 1.1 : 1.0,
                            duration: _anim,
                            child: AnimatedRotation(
                              turns: _hover ? -0.02 : 0,
                              duration: _anim,
                              child: Container(
                                width: 64,
                                height: 64,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(20),
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [a, a.withOpacity(0.45)],
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: a.withOpacity(0.45),
                                      blurRadius: 24,
                                      offset: const Offset(0, 8),
                                    ),
                                  ],
                                ),
                                child: Icon(widget.icon, color: _ink, size: 32),
                              ),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            widget.index,
                            style: TextStyle(
                              fontSize: 44,
                              fontWeight: FontWeight.w800,
                              height: 1,
                              color: Colors.white.withOpacity(0.08),
                            ),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.title,
                            style: const TextStyle(
                              fontSize: 30,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.6,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            widget.subtitle,
                            style: TextStyle(
                              fontSize: 14.5,
                              height: 1.4,
                              color: Colors.white.withOpacity(0.62),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final t in widget.tags)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: a.withOpacity(0.14),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: a.withOpacity(0.35),
                                    ),
                                  ),
                                  child: Text(
                                    t,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: a,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          Row(
                            children: [
                              Text(
                                'Enter workspace',
                                style: TextStyle(
                                  color: a,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(width: 8),
                              AnimatedSlide(
                                offset: Offset(_hover ? 0.4 : 0, 0),
                                duration: _anim,
                                child: Icon(
                                  Icons.arrow_forward_rounded,
                                  color: a,
                                  size: 20,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Glowing border on hover
                Positioned.fill(
                  child: IgnorePointer(
                    child: AnimatedContainer(
                      duration: _anim,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(_radius),
                        border: Border.all(
                          color: a.withOpacity(_hover ? 0.8 : 0),
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                ),

                // Whole-card tap target with ripple (kept on top)
                Positioned.fill(
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(_radius),
                      splashColor: a.withOpacity(0.18),
                      highlightColor: Colors.transparent,
                      onHover: (v) => setState(() => _hover = v),
                      onHighlightChanged: (v) => setState(() => _pressed = v),
                      onTap: widget.onTap,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------- Background with blurred colour blobs ----------
class _Backdrop extends StatelessWidget {
  const _Backdrop();
  @override
  Widget build(BuildContext context) {
    Widget blob(Color c, double size) => Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: c.withOpacity(0.55),
      ),
    );
    return Positioned.fill(
      child: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF0B1220),
                  Color(0xFF111B33),
                  Color(0xFF160F2E),
                ],
              ),
            ),
          ),
          Positioned(top: -120, left: -80, child: blob(_teal, 380)),
          Positioned(top: 220, right: -140, child: blob(_violet, 440)),
          Positioned(bottom: -160, left: 200, child: blob(_sky, 340)),
          Positioned.fill(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 110, sigmaY: 110),
              child: Container(color: Colors.transparent),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------- Top bar with back button for sub screens ----------
class _SubTopBar extends StatelessWidget {
  final String title;
  const _SubTopBar({required this.title});

  @override
  Widget build(BuildContext context) {
    return Glass(
      radius: 20,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Back',
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.arrow_back_rounded),
          ),
          const SizedBox(width: 4),
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              gradient: const LinearGradient(colors: [_violet, _sky]),
            ),
            child: const Icon(
              Icons.trending_up_rounded,
              size: 19,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 12),
          Text(
            title,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
          ),
          const Spacer(),
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.notifications_none_rounded),
          ),
        ],
      ),
    );
  }
}
