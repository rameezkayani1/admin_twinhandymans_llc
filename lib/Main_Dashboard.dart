import 'dart:ui';
import 'package:admin_twinhandymans_llc/Admin/layout/shell.dart';
import 'package:admin_twinhandymans_llc/Admin_sale_dashboard.dart';
import 'package:admin_twinhandymans_llc/Sale_System/Sale_Admin/Sale_Admin.dart';
import 'package:flutter/material.dart';

// TODO: import your existing screens
// import 'customer_admin_screen.dart';
// import 'sales_dashboard_screen.dart';

class AdminApp extends StatelessWidget {
  const AdminApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(brightness: Brightness.dark, useMaterial3: true),
    home: const AdminPortalPage(),
  );
}

// ---------- Palette ----------
const _ink = Color(0xFF0B1220);
const _teal = Color(0xFF2DD4BF);
const _violet = Color(0xFF8B5CF6);
const _sky = Color(0xFF38BDF8);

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

// ---------- Page ----------
class AdminPortalPage extends StatelessWidget {
  const AdminPortalPage({super.key});

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(_portalRoute(screen));
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.of(context).size.width >= 800;

    final customer = _Entrance(
      duration: const Duration(milliseconds: 700),
      child: PortalTile(
        index: '01',
        accent: _teal,
        icon: Icons.groups_rounded,
        title: 'Customers',
        subtitle: 'Accounts, tickets and customer health in one place.',
        tags: const ['Accounts', 'Tickets', 'Health'],
        // TODO: replace with your existing customer admin screen
        onTap: () => _open(context, const Shell()),
      ),
    );

    final sales = _Entrance(
      duration: const Duration(milliseconds: 950),
      child: PortalTile(
        index: '02',
        accent: _violet,
        icon: Icons.trending_up_rounded,
        title: 'Sales Team',
        subtitle: 'Targets, deals and team performance at a glance.',
        tags: const ['Targets', 'Deals', 'Performance'],
        // TODO: replace with your existing sales dashboard screen
        onTap: () => _open(context, const SalesTeamDashboardPage()),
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
                horizontal: wide ? 40 : 16,
                vertical: 24,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1100),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _TopBar(),
                      const SizedBox(height: 44),
                      Text(
                        'WORKSPACES',
                        style: TextStyle(
                          fontSize: 12,
                          letterSpacing: 3,
                          fontWeight: FontWeight.w600,
                          color: _teal.withOpacity(0.9),
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Welcome back, Admin',
                        style: TextStyle(
                          fontSize: 38,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -1,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Select a workspace to continue.',
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.white.withOpacity(0.6),
                        ),
                      ),
                      const SizedBox(height: 32),
                      wide
                          ? Row(
                              children: [
                                Expanded(child: customer),
                                const SizedBox(width: 28),
                                Expanded(child: sales),
                              ],
                            )
                          : Column(
                              children: [
                                customer,
                                const SizedBox(height: 20),
                                sales,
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

  const PortalTile({
    super.key,
    required this.index,
    required this.accent,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.tags,
    required this.onTap,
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
            height: 320,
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

// ---------- Top bar ----------
class _TopBar extends StatelessWidget {
  const _TopBar();
  @override
  Widget build(BuildContext context) {
    return Glass(
      radius: 20,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(11),
              gradient: const LinearGradient(colors: [_teal, _violet]),
            ),
            child: const Icon(Icons.hub_rounded, size: 20, color: Colors.white),
          ),
          const SizedBox(width: 12),
          const Text(
            'Control Center',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
          ),
          const Spacer(),
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.notifications_none_rounded),
          ),
          const SizedBox(width: 4),
          const CircleAvatar(
            radius: 18,
            backgroundColor: Color(0x33FFFFFF),
            child: Text('A', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}
