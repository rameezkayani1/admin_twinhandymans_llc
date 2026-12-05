// // Save as: lib/Admin/pages/sales/admin_sales_shell.dart
// //
// // Glass-design admin shell: sidebar (wide screens) / drawer (phone, tablet)
// // with every sales-admin page in one place.
// //
// // Usage:  Get.to(() => const AdminSalesShell());
// //         Get.to(() => const AdminSalesShell(initialIndex: 1)); // Representatives
// import 'dart:math' as math;
// import 'dart:ui';

// import 'package:flutter/material.dart';

// // ── Tokens ──────────────────────────────────────────────────────────────────
// const _bg = Color(0xFF070F24);
// const _bgMid = Color(0xFF0E1F46);
// const _bgEnd = Color(0xFF1B1646);
// const _accent = Color(0xFF4F8CFF);
// const _accent2 = Color(0xFF7C5CFF);
// const _green = Color(0xFF34D399);
// const _amber = Color(0xFFFFC857);
// const _cyan = Color(0xFF22D3EE);

// // ── Pages shown in the sidebar ──────────────────────────────────────────────
// class _NavItem {
//   const _NavItem(this.icon, this.label, this.subtitle);
//   final IconData icon;
//   final String label, subtitle;
// }

// const _items = <_NavItem>[
//   _NavItem(Icons.space_dashboard_outlined, 'Dashboard', 'Overview and queue'),
//   _NavItem(Icons.groups_2_outlined, 'Representatives', 'Approve and manage'),
//   _NavItem(Icons.assignment_outlined, 'Leads', 'Track every submission'),
//   _NavItem(Icons.payments_outlined, 'Commissions', 'Approve and pay'),
//   _NavItem(Icons.bar_chart_rounded, 'Reports', 'Monthly and annual'),
//   _NavItem(Icons.tune_rounded, 'Promos & settings', 'Rates and team'),
// ];

// // What an administrator can do (shown on the Dashboard page).
// const _abilities = <(IconData, String, Color)>[
//   (Icons.how_to_reg_outlined, 'Approve or reject representatives.', _green),
//   (Icons.assignment_outlined, 'View and manage all submitted leads.', _accent),
//   (
//     Icons.engineering_outlined,
//     'Assign leads to estimators or project managers.',
//     _cyan,
//   ),
//   (
//     Icons.timeline_rounded,
//     'Update lead statuses from submission through project completion.',
//     _amber,
//   ),
//   (
//     Icons.request_quote_outlined,
//     'Record estimates, approved contracts, contract values, and customer payments.',
//     _accent2,
//   ),
//   (
//     Icons.insights_outlined,
//     'View individual representative performance and sales reports.',
//     _green,
//   ),
// ];

// // =========================================================
// // GLASS PRIMITIVE
// // =========================================================
// class GlassBox extends StatelessWidget {
//   const GlassBox({
//     super.key,
//     required this.child,
//     this.radius = 22,
//     this.padding = const EdgeInsets.all(16),
//     this.blur = 22,
//     this.tint,
//   });
//   final Widget child;
//   final double radius, blur;
//   final EdgeInsets padding;
//   final Color? tint;

//   @override
//   Widget build(BuildContext context) {
//     final r = BorderRadius.circular(radius);
//     return ClipRRect(
//       borderRadius: r,
//       child: BackdropFilter(
//         filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
//         child: Container(
//           padding: padding,
//           decoration: BoxDecoration(
//             borderRadius: r,
//             gradient: LinearGradient(
//               begin: Alignment.topLeft,
//               end: Alignment.bottomRight,
//               colors: [
//                 (tint ?? Colors.white).withOpacity(0.14),
//                 (tint ?? Colors.white).withOpacity(0.04),
//               ],
//             ),
//             border: Border.all(color: Colors.white.withOpacity(0.16)),
//             boxShadow: [
//               BoxShadow(
//                 color: Colors.black.withOpacity(0.25),
//                 blurRadius: 30,
//                 offset: const Offset(0, 12),
//               ),
//             ],
//           ),
//           child: child,
//         ),
//       ),
//     );
//   }
// }

// /// Dark gradient with soft colored glows so the glass has something to blur.
// class _GlassBackdrop extends StatelessWidget {
//   const _GlassBackdrop({required this.child});
//   final Widget child;

//   Widget _orb(Color c, double size) => Container(
//     width: size,
//     height: size,
//     decoration: BoxDecoration(
//       shape: BoxShape.circle,
//       gradient: RadialGradient(colors: [c.withOpacity(0.55), c.withOpacity(0)]),
//     ),
//   );

//   @override
//   Widget build(BuildContext context) => Container(
//     decoration: const BoxDecoration(
//       gradient: LinearGradient(
//         begin: Alignment.topLeft,
//         end: Alignment.bottomRight,
//         colors: [_bg, _bgMid, _bgEnd],
//       ),
//     ),
//     child: Stack(
//       children: [
//         Positioned(top: -120, left: -80, child: _orb(_accent, 420)),
//         Positioned(bottom: -140, right: -100, child: _orb(_accent2, 460)),
//         Positioned(top: 260, right: 120, child: _orb(_cyan, 260)),
//         child,
//       ],
//     ),
//   );
// }

// // =========================================================
// // SHELL
// // =========================================================
// class AdminSalesShell extends StatefulWidget {
//   const AdminSalesShell({super.key, this.initialIndex = 0});
//   final int initialIndex;
//   @override
//   State<AdminSalesShell> createState() => _AdminSalesShellState();
// }

// class _AdminSalesShellState extends State<AdminSalesShell> {
//   late int _i = widget.initialIndex.clamp(0, _items.length - 1);
//   final _scaffoldKey = GlobalKey<ScaffoldState>();

//   void _go(int i) => setState(() => _i = i);

//   /// Replace the placeholders below with your real screens.
//   Widget _page() {
//     switch (_i) {
//       case 0:
//         return const _DashboardHome(
//           // return const AdminSalesDashboard();
//         );
//       case 1:
//         return const _Slot(
//           'Representatives',
//           // Put: const RepManagementPage(embedded: true)
//         );
//       default:
//         return _Slot(_items[_i].label);
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     final w = MediaQuery.of(context).size.width;
//     final wide = w >= 1000;
//     return Scaffold(
//       key: _scaffoldKey,
//       backgroundColor: _bg,
//       extendBodyBehindAppBar: true,
//       drawer: wide
//           ? null
//           : Drawer(
//               backgroundColor: Colors.transparent,
//               elevation: 0,
//               width: 290,
//               child: SafeArea(
//                 child: Padding(
//                   padding: const EdgeInsets.fromLTRB(10, 10, 0, 10),
//                   child: _GlassSidebar(
//                     selected: _i,
//                     onTap: (i) {
//                       Navigator.of(context).pop();
//                       _go(i);
//                     },
//                   ),
//                 ),
//               ),
//             ),
//       body: _GlassBackdrop(
//         child: SafeArea(
//           child: Row(
//             children: [
//               if (wide)
//                 Padding(
//                   padding: const EdgeInsets.fromLTRB(16, 16, 0, 16),
//                   child: SizedBox(
//                     width: 270,
//                     child: _GlassSidebar(selected: _i, onTap: _go),
//                   ),
//                 ),
//               Expanded(
//                 child: Column(
//                   children: [
//                     _TopBar(
//                       title: _items[_i].label,
//                       subtitle: _items[_i].subtitle,
//                       showMenu: !wide,
//                       onMenu: () => _scaffoldKey.currentState?.openDrawer(),
//                     ),
//                     Expanded(
//                       child: AnimatedSwitcher(
//                         duration: const Duration(milliseconds: 220),
//                         child: KeyedSubtree(key: ValueKey(_i), child: _page()),
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }

// // =========================================================
// // TOP BAR
// // =========================================================
// class _TopBar extends StatelessWidget {
//   const _TopBar({
//     required this.title,
//     required this.subtitle,
//     required this.showMenu,
//     required this.onMenu,
//   });
//   final String title, subtitle;
//   final bool showMenu;
//   final VoidCallback onMenu;

//   @override
//   Widget build(BuildContext context) => Padding(
//     padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
//     child: GlassBox(
//       radius: 20,
//       padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
//       child: Row(
//         children: [
//           if (showMenu)
//             IconButton(
//               onPressed: onMenu,
//               icon: const Icon(Icons.menu_rounded, color: Colors.white),
//             ),
//           Expanded(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(
//                   title,
//                   style: const TextStyle(
//                     color: Colors.white,
//                     fontSize: 19,
//                     fontWeight: FontWeight.w800,
//                   ),
//                 ),
//                 Text(
//                   subtitle,
//                   style: const TextStyle(color: Colors.white60, fontSize: 12.5),
//                 ),
//               ],
//             ),
//           ),
//           IconButton(
//             onPressed: () {},
//             icon: const Icon(
//               Icons.notifications_none_rounded,
//               color: Colors.white70,
//             ),
//           ),
//           const CircleAvatar(
//             radius: 17,
//             backgroundColor: _accent,
//             child: Icon(Icons.person, size: 19, color: Colors.white),
//           ),
//         ],
//       ),
//     ),
//   );
// }

// // =========================================================
// // GLASS SIDEBAR / DRAWER
// // =========================================================
// class _GlassSidebar extends StatelessWidget {
//   const _GlassSidebar({required this.selected, required this.onTap});
//   final int selected;
//   final ValueChanged<int> onTap;

//   @override
//   Widget build(BuildContext context) => GlassBox(
//     radius: 26,
//     blur: 28,
//     padding: const EdgeInsets.fromLTRB(12, 18, 12, 14),
//     child: Column(
//       crossAxisAlignment: CrossAxisAlignment.stretch,
//       children: [
//         Padding(
//           padding: const EdgeInsets.fromLTRB(8, 0, 8, 20),
//           child: Row(
//             children: [
//               Container(
//                 width: 42,
//                 height: 42,
//                 decoration: BoxDecoration(
//                   borderRadius: BorderRadius.circular(13),
//                   gradient: const LinearGradient(colors: [_accent, _accent2]),
//                 ),
//                 child: const Icon(Icons.handyman_rounded, color: Colors.white),
//               ),
//               const SizedBox(width: 12),
//               const Expanded(
//                 child: Text(
//                   'Twins Handyman\nSales admin',
//                   style: TextStyle(
//                     color: Colors.white,
//                     fontSize: 15.5,
//                     fontWeight: FontWeight.w800,
//                     height: 1.25,
//                   ),
//                 ),
//               ),
//             ],
//           ),
//         ),
//         Expanded(
//           child: ListView.separated(
//             padding: EdgeInsets.zero,
//             itemCount: _items.length,
//             separatorBuilder: (_, __) => const SizedBox(height: 6),
//             itemBuilder: (_, i) =>
//                 _NavTile(_items[i], selected == i, () => onTap(i)),
//           ),
//         ),
//         const Divider(color: Colors.white12),
//         const Padding(
//           padding: EdgeInsets.fromLTRB(8, 4, 8, 0),
//           child: Row(
//             children: [
//               Icon(Icons.shield_outlined, color: Colors.white38, size: 16),
//               SizedBox(width: 8),
//               Text(
//                 'Administrator',
//                 style: TextStyle(color: Colors.white38, fontSize: 12.5),
//               ),
//             ],
//           ),
//         ),
//       ],
//     ),
//   );
// }

// class _NavTile extends StatelessWidget {
//   const _NavTile(this.item, this.selected, this.onTap);
//   final _NavItem item;
//   final bool selected;
//   final VoidCallback onTap;

//   @override
//   Widget build(BuildContext context) => Material(
//     color: Colors.transparent,
//     child: InkWell(
//       borderRadius: BorderRadius.circular(16),
//       onTap: onTap,
//       child: AnimatedContainer(
//         duration: const Duration(milliseconds: 180),
//         padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
//         decoration: BoxDecoration(
//           borderRadius: BorderRadius.circular(16),
//           gradient: selected
//               ? LinearGradient(
//                   colors: [
//                     _accent.withOpacity(0.45),
//                     _accent2.withOpacity(0.25),
//                   ],
//                 )
//               : null,
//           border: Border.all(
//             color: selected
//                 ? Colors.white.withOpacity(0.28)
//                 : Colors.transparent,
//           ),
//         ),
//         child: Row(
//           children: [
//             Icon(
//               item.icon,
//               size: 21,
//               color: selected ? Colors.white : Colors.white60,
//             ),
//             const SizedBox(width: 12),
//             Expanded(
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   Text(
//                     item.label,
//                     style: TextStyle(
//                       color: selected ? Colors.white : Colors.white70,
//                       fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
//                       fontSize: 14,
//                     ),
//                   ),
//                   Text(
//                     item.subtitle,
//                     style: const TextStyle(
//                       color: Colors.white38,
//                       fontSize: 11.5,
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//           ],
//         ),
//       ),
//     ),
//   );
// }

// // =========================================================
// // DASHBOARD HOME (welcome + what admins can do)
// // =========================================================
// class _DashboardHome extends StatelessWidget {
//   const _DashboardHome();

//   @override
//   Widget build(BuildContext context) => SingleChildScrollView(
//     padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
//     child: Center(
//       child: ConstrainedBox(
//         constraints: const BoxConstraints(maxWidth: 1100),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             GlassBox(
//               padding: const EdgeInsets.all(22),
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: const [
//                   Text(
//                     'Manage your sales team in one place',
//                     style: TextStyle(
//                       color: Colors.white,
//                       fontSize: 24,
//                       fontWeight: FontWeight.w800,
//                       height: 1.2,
//                     ),
//                   ),
//                   SizedBox(height: 8),
//                   Text(
//                     'From a rep submitting a lead to the final commission payout, '
//                     'everything is tracked here.',
//                     style: TextStyle(
//                       color: Colors.white70,
//                       fontSize: 14.5,
//                       height: 1.45,
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//             const SizedBox(height: 16),
//             const Padding(
//               padding: EdgeInsets.only(left: 4, bottom: 10),
//               child: Text(
//                 'What you can do',
//                 style: TextStyle(
//                   color: Colors.white,
//                   fontSize: 17,
//                   fontWeight: FontWeight.w800,
//                 ),
//               ),
//             ),
//             LayoutBuilder(
//               builder: (_, b) {
//                 final cols = math.max(1, (b.maxWidth / 320).floor());
//                 final w = (b.maxWidth - (cols - 1) * 12) / cols;
//                 return Wrap(
//                   spacing: 12,
//                   runSpacing: 12,
//                   children: [
//                     for (final a in _abilities)
//                       SizedBox(
//                         width: w,
//                         child: GlassBox(
//                           radius: 20,
//                           child: Row(
//                             crossAxisAlignment: CrossAxisAlignment.start,
//                             children: [
//                               Container(
//                                 width: 42,
//                                 height: 42,
//                                 decoration: BoxDecoration(
//                                   color: a.$3.withOpacity(0.18),
//                                   borderRadius: BorderRadius.circular(13),
//                                   border: Border.all(
//                                     color: a.$3.withOpacity(0.45),
//                                   ),
//                                 ),
//                                 child: Icon(a.$1, color: a.$3, size: 21),
//                               ),
//                               const SizedBox(width: 12),
//                               Expanded(
//                                 child: Padding(
//                                   padding: const EdgeInsets.only(top: 2),
//                                   child: Text(
//                                     a.$2,
//                                     style: const TextStyle(
//                                       color: Colors.white,
//                                       fontSize: 14,
//                                       fontWeight: FontWeight.w600,
//                                       height: 1.4,
//                                     ),
//                                   ),
//                                 ),
//                               ),
//                             ],
//                           ),
//                         ),
//                       ),
//                   ],
//                 );
//               },
//             ),
//             const SizedBox(height: 16),
//             // ↓ Your real dashboard content goes here.
//             // const AdminSalesDashboard()  (use its body, see notes)
//           ],
//         ),
//       ),
//     ),
//   );
// }

// // Placeholder for any page that is not designed yet.
// class _Slot extends StatelessWidget {
//   const _Slot(this.name);
//   final String name;

//   @override
//   Widget build(BuildContext context) => Padding(
//     padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
//     child: GlassBox(
//       child: SizedBox.expand(
//         child: Center(
//           child: Column(
//             mainAxisSize: MainAxisSize.min,
//             children: [
//               const Icon(
//                 Icons.widgets_outlined,
//                 color: Colors.white38,
//                 size: 40,
//               ),
//               const SizedBox(height: 10),
//               Text(
//                 '$name page goes here',
//                 style: const TextStyle(color: Colors.white60, fontSize: 14.5),
//               ),
//             ],
//           ),
//         ),
//       ),
//     ),
//   );
// }
