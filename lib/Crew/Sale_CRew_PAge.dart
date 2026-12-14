import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

// =========================================================
// CREW DASHBOARD  (professional design, stage-wise flow)
//
// Stages (crewStatus values are unchanged, so your admin side keeps working):
//   pending   -> crew sees the job: Accept / Decline
//   accepted  -> crew MUST add BEFORE photos/videos, then taps "Start work"
//                (writes crewWorkStartedAt)
//   started   -> crew works, MUST add AFTER photos/videos + note, then "Complete"
//   completed -> read-only, before / after shown
//   declined
//
// Needed packages (pubspec.yaml):
//   firebase_storage, image_picker, url_launcher
//
// Open with:
//   Get.to(() => const CrewJobsPage());
//
// Sign out: by default it signs out and goes back to the first screen.
// If your login screen is NOT the first screen, pass it like this:
//   CrewJobsPage(onSignedOut: () => Get.offAll(() => const LoginPage()))
// =========================================================

// ── Design tokens ───────────────────────────────────────────────────────────
const _cOrange = Color(0xFFE96D00);
const _cNavy = Color(0xFF151A3D);
const _cGreen = Color(0xFF15875A);
const _cRed = Color(0xFFD13B3B);
const _cAmber = Color(0xFFB77400);
const _cBlue = Color(0xFF2563C9);
const _cBg = Color(0xFFF4F6FA);
const _cLine = Color(0xFFE3E7EF);
const _cInk = Color(0xFF171B2E);
const _cMuted = Color(0xFF667085);

Color _a(Color c, double o) => c.withAlpha((o * 255).round());

// ── Helpers ─────────────────────────────────────────────────────────────────
bool _isTeamRole(String r) {
  final x = r.toLowerCase().trim();
  if (x.isEmpty) return false;
  return x.contains('crew') ||
      x.contains('manager') ||
      x.contains('team') ||
      x.contains('staff') ||
      x.contains('worker') ||
      x.contains('technician') ||
      x == 'user';
}

String _s(Map<String, dynamic> m, String k) => (m[k] ?? '').toString().trim();

DateTime? _dt(dynamic v) => v is Timestamp ? v.toDate() : null;

String _fmt(DateTime? d) {
  if (d == null) return '—';
  const m = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${d.day} ${m[d.month - 1]} ${d.year}';
}

/// pending | accepted | completed | declined
String _crewSt(Map<String, dynamic> m) {
  final v = _s(m, 'crewStatus');
  return v.isEmpty ? 'pending' : v;
}

/// pending | accepted | started | completed | declined
String _stage(Map<String, dynamic> m) {
  final cs = _crewSt(m);
  if (cs == 'accepted' && _dt(m['crewWorkStartedAt']) != null) return 'started';
  return cs;
}

String _customer(Map<String, dynamic> m) {
  final a = _s(m, 'customerName');
  return a.isNotEmpty
      ? a
      : (_s(m, 'customer').isNotEmpty ? _s(m, 'customer') : 'Customer');
}

String _desc(Map<String, dynamic> m) {
  final a = _s(m, 'description');
  return a.isNotEmpty ? a : _s(m, 'desc');
}

List<String> _photos(Map<String, dynamic> m) {
  final p = m['photos'];
  if (p is List) return p.map((e) => e.toString()).toList();
  return const [];
}

/// before / after media: list of {url, type: image|video, path, at, by}
List<Map<String, dynamic>> _media(Map<String, dynamic> m, String key) {
  final p = m[key];
  if (p is! List) return const [];
  return [
    for (final e in p)
      if (e is Map) Map<String, dynamic>.from(e),
  ];
}

Color _stColor(String st) {
  switch (st) {
    case 'accepted':
      return _cOrange;
    case 'started':
      return _cBlue;
    case 'completed':
      return _cGreen;
    case 'declined':
      return _cRed;
    default:
      return _cAmber;
  }
}

String _stLabel(String st) {
  switch (st) {
    case 'accepted':
      return 'Accepted';
    case 'started':
      return 'In progress';
    case 'completed':
      return 'Completed';
    case 'declined':
      return 'Declined';
    default:
      return 'New';
  }
}

// ── UI building blocks ──────────────────────────────────────────────────────
ThemeData _theme() => ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(seedColor: _cNavy, primary: _cNavy),
  scaffoldBackgroundColor: _cBg,
);

class _Card extends StatelessWidget {
  const _Card({
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.accent,
    this.onTap,
  });
  final Widget child;
  final EdgeInsets padding;
  final Color? accent;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: BorderSide(
        color: accent ?? _cLine,
        width: accent != null ? 1.5 : 1,
      ),
    ),
    child: InkWell(
      onTap: onTap,
      child: Padding(padding: padding, child: child),
    ),
  );
}

class _PageScaffold extends StatelessWidget {
  const _PageScaffold({
    required this.title,
    required this.body,
    this.bottom,
    this.actions,
  });
  final String title;
  final Widget body;
  final Widget? bottom;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) => Theme(
    data: _theme(),
    child: Scaffold(
      backgroundColor: _cBg,
      appBar: AppBar(
        backgroundColor: _cNavy,
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        actions: actions,
        title: Text(
          title,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
        ),
      ),
      body: body,
      bottomNavigationBar: bottom,
    ),
  );
}

class _Pill extends StatelessWidget {
  const _Pill(this.text, this.color);
  final String text;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: _a(color, 0.10),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      text,
      style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12),
    ),
  );
}

class _Message extends StatelessWidget {
  const _Message(this.icon, this.text);
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 44, color: const Color(0xFF98A2B3)),
          const SizedBox(height: 10),
          Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(color: _cMuted),
          ),
        ],
      ),
    ),
  );
}

class _AskDialog extends StatefulWidget {
  const _AskDialog({
    required this.title,
    required this.label,
    required this.required,
    required this.confirm,
    this.initial = '',
  });
  final String title, label, confirm, initial;
  final bool required;

  @override
  State<_AskDialog> createState() => _AskDialogState();
}

class _AskDialogState extends State<_AskDialog> {
  late final TextEditingController _ctl = TextEditingController(
    text: widget.initial,
  );

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: TextField(
      controller: _ctl,
      maxLines: 3,
      autofocus: true,
      decoration: InputDecoration(labelText: widget.label),
      onChanged: (_) => setState(() {}),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: (widget.required && _ctl.text.trim().isEmpty)
            ? null
            : () => Navigator.pop(context, _ctl.text.trim()),
        child: Text(widget.confirm),
      ),
    ],
  );
}

// =========================================================
// DASHBOARD
// =========================================================
class CrewJobsPage extends StatefulWidget {
  const CrewJobsPage({super.key, this.onSignedOut});

  /// Optional: where to go after sign out.
  final VoidCallback? onSignedOut;

  @override
  State<CrewJobsPage> createState() => _CrewJobsPageState();
}

class _CrewJobsPageState extends State<CrewJobsPage> {
  final _db = FirebaseFirestore.instance;
  final String? _uid = FirebaseAuth.instance.currentUser?.uid;
  late final Future<DocumentSnapshot<Map<String, dynamic>>>? _me = _uid == null
      ? null
      : _db.collection('users').doc(_uid).get();

  String _tab = 'pending';
  bool _signedOut = false;

  static const _tabs = {
    'pending': 'New',
    'accepted': 'Active',
    'completed': 'Completed',
    'declined': 'Declined',
  };

  static const _tabIcons = {
    'pending': Icons.notifications_active_outlined,
    'accepted': Icons.construction_rounded,
    'completed': Icons.task_alt_rounded,
    'declined': Icons.cancel_outlined,
  };

  // ---------- sign out ----------
  Future<void> _signOut() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text('You will need to log in again to see your jobs.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    // Remove the job stream first, so it does not fail after sign out.
    setState(() => _signedOut = true);
    try {
      await FirebaseAuth.instance.signOut();
    } catch (e) {
      if (!mounted) return;
      setState(() => _signedOut = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not sign out: $e')));
      return;
    }
    if (!mounted) return;
    if (widget.onSignedOut != null) {
      widget.onSignedOut!();
    } else {
      Navigator.of(context).popUntil((r) => r.isFirst);
    }
  }

  /// Simple page used for loading / error / blocked states.
  Widget _plain(Widget body) => _PageScaffold(
    title: 'Crew Dashboard',
    actions: [
      if (_uid != null && !_signedOut)
        IconButton(
          tooltip: 'Sign out',
          onPressed: _signOut,
          icon: const Icon(Icons.logout_rounded),
        ),
    ],
    body: body,
  );

  @override
  Widget build(BuildContext context) {
    if (_signedOut) {
      return _plain(
        const _Message(Icons.lock_outline, 'You have been signed out.'),
      );
    }
    if (_uid == null) {
      return _plain(
        const _Message(Icons.lock_outline, 'Please log in to see your jobs.'),
      );
    }
    return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      future: _me,
      builder: (_, me) {
        if (me.hasError) {
          return _plain(
            _Message(
              Icons.error_outline,
              'Could not check your account: ${me.error}',
            ),
          );
        }
        if (!me.hasData) {
          return _plain(const Center(child: CircularProgressIndicator()));
        }
        final user = me.data!.data() ?? {};
        if (!_isTeamRole(_s(user, 'role'))) {
          return _plain(
            const _Message(
              Icons.block,
              'This area is only for crew and team members.',
            ),
          );
        }
        return _dashboard(user);
      },
    );
  }

  Widget _dashboard(
    Map<String, dynamic> user,
  ) => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: _db
        .collection('leads')
        .where('crewUid', isEqualTo: _uid)
        .snapshots(),
    builder: (_, snap) {
      if (snap.hasError) {
        return _plain(
          _Message(Icons.error_outline, 'Could not load jobs: ${snap.error}'),
        );
      }
      if (!snap.hasData) {
        return _plain(const Center(child: CircularProgressIndicator()));
      }
      final docs = snap.data!.docs.toList()
        ..sort((a, b) {
          final x =
              _dt(a.data()['updatedAt']) ??
              _dt(a.data()['createdAt']) ??
              DateTime(2000);
          final y =
              _dt(b.data()['updatedAt']) ??
              _dt(b.data()['createdAt']) ??
              DateTime(2000);
          return y.compareTo(x);
        });
      int count(String t) => docs.where((d) => _crewSt(d.data()) == t).length;
      final shown = docs.where((d) => _crewSt(d.data()) == _tab).toList();

      final name = _s(user, 'name').isNotEmpty
          ? _s(user, 'name')
          : _s(user, 'fullName').isNotEmpty
          ? _s(user, 'fullName')
          : (FirebaseAuth.instance.currentUser?.displayName ?? '')
                .trim()
                .isNotEmpty
          ? FirebaseAuth.instance.currentUser!.displayName!.trim()
          : 'Crew member';
      final role = _s(user, 'role');

      return Theme(
        data: _theme(),
        child: LayoutBuilder(
          builder: (_, box) {
            final desktop = box.maxWidth >= 1000;
            final content = _content(shown, count, name, desktop);
            if (desktop) {
              return Scaffold(
                backgroundColor: _cBg,
                body: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _sidebar(name, role, count),
                    Expanded(child: SafeArea(child: content)),
                  ],
                ),
              );
            }
            return Scaffold(
              backgroundColor: _cBg,
              appBar: AppBar(
                backgroundColor: _cNavy,
                foregroundColor: Colors.white,
                elevation: 0,
                scrolledUnderElevation: 0,
                systemOverlayStyle: SystemUiOverlayStyle.light,
                title: const Text(
                  'Crew Dashboard',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
                ),
                actions: [
                  TextButton.icon(
                    onPressed: _signOut,
                    style: TextButton.styleFrom(foregroundColor: Colors.white),
                    icon: const Icon(Icons.logout_rounded, size: 18),
                    label: const Text('Sign out'),
                  ),
                  const SizedBox(width: 8),
                ],
              ),
              body: SafeArea(top: false, child: content),
            );
          },
        ),
      );
    },
  );

  Widget _avatar(String name, {double r = 22}) => CircleAvatar(
    radius: r,
    backgroundColor: _cOrange,
    child: Text(
      name.isEmpty ? 'C' : name.characters.first.toUpperCase(),
      style: TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w800,
        fontSize: r * 0.8,
      ),
    ),
  );

  Widget _sidebar(String name, String role, int Function(String) count) =>
      Material(
        color: _cNavy,
        child: SizedBox(
          width: 252,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Padding(
                    padding: EdgeInsets.fromLTRB(8, 4, 8, 24),
                    child: Row(
                      children: [
                        Icon(Icons.handyman_rounded, color: _cOrange),
                        SizedBox(width: 10),
                        Text(
                          'Crew Dashboard',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 17,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      children: [
                        for (final e in _tabs.entries)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: ListTile(
                              selected: _tab == e.key,
                              selectedTileColor: const Color(0x24FFFFFF),
                              textColor: Colors.white70,
                              iconColor: Colors.white70,
                              selectedColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              leading: Icon(_tabIcons[e.key], size: 20),
                              title: Text('${e.value} jobs'),
                              trailing: Text('${count(e.key)}'),
                              onTap: () => setState(() => _tab = e.key),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const Divider(color: Colors.white24),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _avatar(name, r: 18),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              role,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white60,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _signOut,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white30),
                      minimumSize: const Size.fromHeight(44),
                    ),
                    icon: const Icon(Icons.logout_rounded, size: 18),
                    label: const Text('Sign out'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

  Widget _content(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> shown,
    int Function(String) count,
    String name,
    bool desktop,
  ) => LayoutBuilder(
    builder: (_, box) {
      final pad = desktop ? 28.0 : 14.0;
      final inner = (box.maxWidth - pad * 2).clamp(0.0, 1100.0).toDouble();
      final statW = inner >= 700 ? (inner - 36) / 4 : (inner - 12) / 2;
      final cardW = inner >= 760 ? (inner - 12) / 2 : inner;
      return SingleChildScrollView(
        padding: EdgeInsets.all(pad),
        child: Center(
          child: SizedBox(
            width: inner,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _welcome(name, count('pending'), count('accepted')),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (final e in _tabs.entries)
                      SizedBox(
                        width: statW,
                        child: _statCard(e.key, e.value, count(e.key)),
                      ),
                  ],
                ),
                const SizedBox(height: 24),
                Text(
                  '${_tabs[_tab]} jobs (${shown.length})',
                  style: const TextStyle(
                    color: _cInk,
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 12),
                if (shown.isEmpty)
                  _Card(
                    child: _Message(
                      Icons.inbox_outlined,
                      'No ${_tabs[_tab]!.toLowerCase()} jobs.',
                    ),
                  )
                else
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      for (final d in shown)
                        SizedBox(width: cardW, child: _JobCard(d.id, d.data())),
                    ],
                  ),
              ],
            ),
          ),
        ),
      );
    },
  );

  Widget _welcome(String name, int fresh, int active) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(16),
      gradient: const LinearGradient(colors: [_cNavy, Color(0xFF2B3478)]),
    ),
    child: Row(
      children: [
        _avatar(name, r: 26),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Welcome, $name',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 20,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${_fmt(DateTime.now())}  •  $fresh new, $active active',
                style: const TextStyle(color: Colors.white70, fontSize: 13),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _statCard(String key, String label, int value) {
    final color = _stColor(key);
    return _Card(
      accent: _tab == key ? color : null,
      padding: const EdgeInsets.all(14),
      onTap: () => setState(() => _tab = key),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _a(color, 0.10),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(_tabIcons[key], color: color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$value',
                  style: const TextStyle(
                    color: _cInk,
                    fontWeight: FontWeight.w800,
                    fontSize: 22,
                  ),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: _cMuted, fontSize: 12.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _JobCard extends StatelessWidget {
  const _JobCard(this.id, this.d);
  final String id;
  final Map<String, dynamic> d;

  Widget _tag(String t, bool ok) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: _a(ok ? _cGreen : _cMuted, 0.10),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          ok ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
          size: 13,
          color: ok ? _cGreen : _cMuted,
        ),
        const SizedBox(width: 4),
        Text(
          t,
          style: TextStyle(
            fontSize: 11.5,
            color: ok ? _cGreen : _cMuted,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final st = _stage(d);
    final showTags = st == 'accepted' || st == 'started' || st == 'completed';
    return _Card(
      onTap: () => Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => CrewJobDetailPage(leadId: id))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _customer(d),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _cInk,
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _Pill(_stLabel(st), _stColor(st)),
            ],
          ),
          const SizedBox(height: 8),
          if (_s(d, 'service').isNotEmpty)
            Row(
              children: [
                const Icon(Icons.handyman_outlined, size: 16, color: _cOrange),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    _s(d, 'service'),
                    style: const TextStyle(color: _cInk),
                  ),
                ),
              ],
            ),
          if (_s(d, 'address').isNotEmpty) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.place_outlined, size: 16, color: _cOrange),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    _s(d, 'address'),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: _cMuted),
                  ),
                ),
              ],
            ),
          ],
          if (showTags) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _tag('Before', _media(d, 'beforeMedia').isNotEmpty),
                _tag('After', _media(d, 'afterMedia').isNotEmpty),
              ],
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Text(
                'Sent ${_fmt(_dt(d['updatedAt']) ?? _dt(d['createdAt']))}',
                style: const TextStyle(color: _cMuted, fontSize: 12),
              ),
              const Spacer(),
              const Text(
                'View details',
                style: TextStyle(color: _cOrange, fontWeight: FontWeight.w800),
              ),
              const Icon(Icons.chevron_right_rounded, color: _cOrange),
            ],
          ),
        ],
      ),
    );
  }
}

// =========================================================
// JOB DETAIL  (stage-wise: accept -> before media -> start -> after media -> complete)
// =========================================================
class CrewJobDetailPage extends StatefulWidget {
  const CrewJobDetailPage({super.key, required this.leadId});
  final String leadId;

  @override
  State<CrewJobDetailPage> createState() => _CrewJobDetailPageState();
}

class _CrewJobDetailPageState extends State<CrewJobDetailPage> {
  final _db = FirebaseFirestore.instance;
  final _uid = FirebaseAuth.instance.currentUser?.uid ?? '';
  final _noteCtl = TextEditingController();
  final _picker = ImagePicker();
  bool _noteInit = false;
  bool _busy = false;
  String? _uploadingKind; // 'before' | 'after'
  String _uploadMsg = '';

  DocumentReference<Map<String, dynamic>> get _ref =>
      _db.collection('leads').doc(widget.leadId);

  @override
  void dispose() {
    _noteCtl.dispose();
    super.dispose();
  }

  void _toast(String m, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(m),
        backgroundColor: error ? _cRed : _cGreen,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<String?> _ask(
    String title,
    String label, {
    required bool required,
    String confirm = 'Submit',
    String initial = '',
  }) => showDialog<String>(
    context: context,
    builder: (_) => _AskDialog(
      title: title,
      label: label,
      required: required,
      confirm: confirm,
      initial: initial,
    ),
  );

  /// Updates the lead and writes one history entry in a single batch.
  Future<void> _commit(
    Map<String, dynamic> fields,
    String action,
    String message,
    String done,
  ) async {
    setState(() => _busy = true);
    try {
      final batch = _db.batch();
      batch.update(_ref, {
        ...fields,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      batch.set(_ref.collection('history').doc(), {
        'action': action,
        'message': message,
        'by': _uid,
        'at': FieldValue.serverTimestamp(),
      });
      await batch.commit();
      _toast(done);
    } on FirebaseException catch (e) {
      _toast(
        e.code == 'permission-denied'
            ? 'Permission denied. Ask the admin to update the Firestore rules.'
            : (e.message ?? e.code),
        error: true,
      );
    } catch (e) {
      _toast('$e', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _who(Map<String, dynamic> d) =>
      _s(d, 'crewName').isEmpty ? 'Crew' : _s(d, 'crewName');

  // ---------- stage actions ----------
  Future<void> _accept(Map<String, dynamic> d) async {
    final st = _s(d, 'status');
    await _commit(
      {
        'crewStatus': 'accepted',
        'crewAcceptedAt': FieldValue.serverTimestamp(),
        if (st == 'won' || st == 'crew_assign') 'status': 'in_progress',
      },
      'crew_accepted',
      '${_who(d)} accepted the work',
      'Job accepted. Now add BEFORE photos / video.',
    );
  }

  Future<void> _decline(Map<String, dynamic> d) async {
    final why = await _ask(
      'Decline this job?',
      'Reason (required)',
      required: true,
      confirm: 'Decline',
    );
    if (why == null) return;
    await _commit(
      {'crewStatus': 'declined', 'crewDeclineReason': why},
      'crew_declined',
      '${_who(d)} declined the work. $why',
      'Job declined',
    );
  }

  Future<void> _start(Map<String, dynamic> d) async {
    if (_media(d, 'beforeMedia').isEmpty) {
      _toast('Add at least 1 BEFORE photo or video first.', error: true);
      return;
    }
    await _commit(
      {'crewWorkStartedAt': FieldValue.serverTimestamp()},
      'crew_started',
      '${_who(d)} started the work (${_media(d, 'beforeMedia').length} before file(s))',
      'Work started',
    );
  }

  Future<void> _complete(Map<String, dynamic> d) async {
    if (_media(d, 'afterMedia').isEmpty) {
      _toast('Add at least 1 AFTER photo or video first.', error: true);
      return;
    }
    final note = await _ask(
      'Mark work completed?',
      'Completion note (what was done)',
      required: true,
      confirm: 'Complete',
      initial: _noteCtl.text.trim(),
    );
    if (note == null) return;
    final st = _s(d, 'status');
    await _commit(
      {
        'crewStatus': 'completed',
        'crewCompletedAt': FieldValue.serverTimestamp(),
        'crewNote': note,
        if (st == 'in_progress') 'status': 'work_completed',
      },
      'crew_completed',
      '${_who(d)} completed the work. $note',
      'Work marked as completed',
    );
  }

  Future<void> _saveNote() async {
    final t = _noteCtl.text.trim();
    if (t.isEmpty) return;
    setState(() => _busy = true);
    try {
      await _ref.update({
        'crewNote': t,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      _toast('Note saved');
    } on FirebaseException catch (e) {
      _toast(e.message ?? e.code, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // ---------- before / after media ----------
  Future<String?> _pickSource() => showModalBottomSheet<String>(
    context: context,
    backgroundColor: Colors.white,
    showDragHandle: true,
    builder: (ctx) {
      Widget tile(IconData i, String t, String v) => ListTile(
        leading: Icon(i, color: _cOrange),
        title: Text(t, style: const TextStyle(color: _cInk)),
        onTap: () => Navigator.pop(ctx, v),
      );
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              tile(Icons.photo_camera_outlined, 'Take photo', 'photo'),
              tile(Icons.videocam_outlined, 'Record video', 'video'),
              tile(
                Icons.photo_library_outlined,
                'Photos from gallery',
                'gphoto',
              ),
              tile(
                Icons.video_library_outlined,
                'Video from gallery',
                'gvideo',
              ),
            ],
          ),
        ),
      );
    },
  );

  Future<void> _addMedia(String kind) async {
    if (_uploadingKind != null) return;
    final choice = await _pickSource();
    if (choice == null) return;

    List<XFile> files = [];
    final isVideo = choice == 'video' || choice == 'gvideo';
    try {
      switch (choice) {
        case 'photo':
          final f = await _picker.pickImage(
            source: ImageSource.camera,
            imageQuality: 80,
            maxWidth: 1920,
          );
          if (f != null) files = [f];
          break;
        case 'video':
          final f = await _picker.pickVideo(
            source: ImageSource.camera,
            maxDuration: const Duration(minutes: 2),
          );
          if (f != null) files = [f];
          break;
        case 'gphoto':
          files = await _picker.pickMultiImage(
            imageQuality: 80,
            maxWidth: 1920,
          );
          break;
        case 'gvideo':
          final f = await _picker.pickVideo(source: ImageSource.gallery);
          if (f != null) files = [f];
          break;
      }
    } catch (e) {
      _toast('Could not open camera / gallery: $e', error: true);
      return;
    }
    if (files.isEmpty || !mounted) return;

    setState(() {
      _uploadingKind = kind;
      _uploadMsg = 'Uploading 1/${files.length}...';
    });

    final added = <Map<String, dynamic>>[];
    try {
      for (var i = 0; i < files.length; i++) {
        if (mounted)
          setState(() => _uploadMsg = 'Uploading ${i + 1}/${files.length}...');
        final f = files[i];
        final bytes = await f.readAsBytes();
        final dot = f.name.lastIndexOf('.');
        var ext = dot >= 0 ? f.name.substring(dot + 1).toLowerCase() : '';
        if (ext.isEmpty) ext = isVideo ? 'mp4' : 'jpg';
        final ts = DateTime.now().millisecondsSinceEpoch;
        final path = 'leads/${widget.leadId}/$kind/${ts}_$i.$ext';
        final sref = FirebaseStorage.instance.ref(path);
        final ctype = isVideo
            ? 'video/${ext == 'mov' ? 'quicktime' : ext}'
            : 'image/${ext == 'jpg' ? 'jpeg' : ext}';
        await sref.putData(bytes, SettableMetadata(contentType: ctype));
        final url = await sref.getDownloadURL();
        added.add({
          'url': url,
          'type': isVideo ? 'video' : 'image',
          'path': path,
          'at': ts,
          'by': _uid,
        });
      }
    } on FirebaseException catch (e) {
      _toast(
        e.code == 'unauthorized'
            ? 'Upload not allowed. Ask the admin to update Storage rules.'
            : (e.message ?? e.code),
        error: true,
      );
    } catch (e) {
      _toast('Upload failed: $e', error: true);
    }

    // Save whatever was uploaded (even if a later file failed).
    if (added.isNotEmpty) {
      try {
        await _ref.update({
          '${kind}Media': FieldValue.arrayUnion(added),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        _toast('${added.length} file(s) added');
      } on FirebaseException catch (e) {
        _toast(e.message ?? e.code, error: true);
      }
    }
    if (mounted) setState(() => _uploadingKind = null);
  }

  Future<void> _removeMedia(String kind, Map<String, dynamic> m) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove this file?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await _ref.update({
        '${kind}Media': FieldValue.arrayRemove([m]),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      final p = (m['path'] ?? '').toString();
      if (p.isNotEmpty) {
        try {
          await FirebaseStorage.instance.ref(p).delete();
        } catch (_) {}
      }
    } on FirebaseException catch (e) {
      _toast(e.message ?? e.code, error: true);
    }
  }

  void _openMedia(Map<String, dynamic> m) {
    final url = (m['url'] ?? '').toString();
    if (url.isEmpty) return;
    if (m['type'] == 'video') {
      launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      return;
    }
    _openImage(url);
  }

  void _openImage(String url) => showDialog(
    context: context,
    builder: (_) => Dialog(
      backgroundColor: Colors.black,
      insetPadding: const EdgeInsets.all(12),
      child: InteractiveViewer(
        child: Image.network(
          url,
          errorBuilder: (_, __, ___) => const Padding(
            padding: EdgeInsets.all(32),
            child: Icon(Icons.broken_image_outlined, color: Colors.white54),
          ),
        ),
      ),
    ),
  );

  // ---------- build ----------
  @override
  Widget build(BuildContext context) =>
      StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: _ref.snapshots(),
        builder: (_, snap) {
          if (snap.hasError) {
            return _PageScaffold(
              title: 'Job',
              body: _Message(
                Icons.error_outline,
                'Could not open this job: ${snap.error}',
              ),
            );
          }
          if (!snap.hasData) {
            return const _PageScaffold(
              title: 'Job',
              body: Center(child: CircularProgressIndicator()),
            );
          }
          final d = snap.data!.data();
          if (d == null || _s(d, 'crewUid') != _uid) {
            return const _PageScaffold(
              title: 'Job',
              body: _Message(
                Icons.block,
                'This job is not assigned to you (any more).',
              ),
            );
          }
          if (!_noteInit) {
            _noteInit = true;
            _noteCtl.text = _s(d, 'crewNote');
          }
          final cs = _crewSt(d);
          final stage = _stage(d);
          return _PageScaffold(
            title: _customer(d),
            bottom: _bar(d, stage),
            body: LayoutBuilder(
              builder: (_, box) {
                final wide = box.maxWidth >= 900;
                final cards = <Widget>[
                  _customerCard(d),
                  _jobCard(d),
                  if (_s(d, 'contractNote').isNotEmpty) _scopeCard(d),
                  if (_photos(d).isNotEmpty) _photosCard(d),
                  if (stage == 'accepted' ||
                      stage == 'started' ||
                      stage == 'completed')
                    _mediaCard(d, 'before', editable: stage == 'accepted'),
                  if (stage == 'started' || stage == 'completed')
                    _mediaCard(d, 'after', editable: stage == 'started'),
                  if (cs == 'accepted' || cs == 'completed') _noteCard(cs),
                ];
                return SingleChildScrollView(
                  padding: const EdgeInsets.all(12),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: wide ? 1100 : 760),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _banner(d, stage),
                          const SizedBox(height: 12),
                          _grid(cards, wide),
                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          );
        },
      );

  Widget _grid(List<Widget> items, bool wide) {
    Widget col(List<Widget> w) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < w.length; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          w[i],
        ],
      ],
    );
    if (!wide || items.length < 2) return col(items);
    final l = <Widget>[], r = <Widget>[];
    for (var i = 0; i < items.length; i++) {
      (i.isEven ? l : r).add(items[i]);
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: col(l)),
        const SizedBox(width: 12),
        Expanded(child: col(r)),
      ],
    );
  }

  // ---------- sections ----------
  Widget _stepper(String stage) {
    const labels = ['Assigned', 'Accepted', 'In progress', 'Completed'];
    final idx =
        {'pending': 0, 'accepted': 1, 'started': 2, 'completed': 3}[stage] ?? 0;
    return Row(
      children: [
        for (var i = 0; i < labels.length; i++)
          Expanded(
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 2,
                        color: i == 0
                            ? Colors.transparent
                            : (i <= idx ? _cOrange : _cLine),
                      ),
                    ),
                    Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i <= idx ? _cOrange : Colors.white,
                        border: Border.all(color: i <= idx ? _cOrange : _cLine),
                      ),
                      child: Icon(
                        i < idx ? Icons.check_rounded : Icons.circle,
                        size: i < idx ? 16 : 8,
                        color: Colors.white,
                      ),
                    ),
                    Expanded(
                      child: Container(
                        height: 2,
                        color: i == labels.length - 1
                            ? Colors.transparent
                            : (i < idx ? _cOrange : _cLine),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  labels[i],
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: i == idx ? FontWeight.w800 : FontWeight.w500,
                    color: i <= idx ? _cInk : _cMuted,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _banner(Map<String, dynamic> d, String stage) {
    final c = _stColor(stage);
    final text = switch (stage) {
      'pending' =>
        'This job was sent to you. Review the details, then accept or decline.',
      'accepted' =>
        'Accepted. Before you start, add BEFORE photos / video of the site, then tap "Start work".',
      'started' =>
        'Work in progress. When finished, add AFTER photos / video and mark the work completed.',
      'completed' =>
        'Work completed on ${_fmt(_dt(d['crewCompletedAt']))}. Thank you!',
      _ => 'You declined this job. ${_s(d, 'crewDeclineReason')}',
    };
    return _Card(
      accent: _a(c, 0.45),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  text,
                  style: const TextStyle(color: _cInk, height: 1.35),
                ),
              ),
              const SizedBox(width: 10),
              _Pill(_stLabel(stage), c),
            ],
          ),
          if (stage != 'declined') ...[
            const SizedBox(height: 16),
            _stepper(stage),
          ],
        ],
      ),
    );
  }

  Widget _section(String title, IconData icon, Widget child) => _Card(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(icon, color: _cOrange, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  color: _cInk,
                  fontWeight: FontWeight.w800,
                  fontSize: 15.5,
                ),
              ),
            ),
          ],
        ),
        const Divider(height: 22, color: _cLine),
        child,
      ],
    ),
  );

  Widget _kv(String k, String v, {bool copy = false}) {
    if (v.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 104,
            child: Text(
              k,
              style: const TextStyle(color: _cMuted, fontSize: 13),
            ),
          ),
          Expanded(
            child: Text(
              v,
              style: const TextStyle(color: _cInk, fontWeight: FontWeight.w600),
            ),
          ),
          if (copy)
            InkWell(
              onTap: () {
                Clipboard.setData(ClipboardData(text: v));
                _toast('Copied');
              },
              child: const Padding(
                padding: EdgeInsets.only(left: 8),
                child: Icon(Icons.copy_rounded, size: 18, color: _cOrange),
              ),
            ),
        ],
      ),
    );
  }

  Widget _customerCard(Map<String, dynamic> d) => _section(
    'Customer',
    Icons.person_outline,
    Column(
      children: [
        _kv('Name', _customer(d)),
        _kv('Phone', _s(d, 'phone'), copy: true),
        _kv('Email', _s(d, 'email'), copy: true),
        _kv('Address', _s(d, 'address'), copy: true),
      ],
    ),
  );

  Widget _jobCard(Map<String, dynamic> d) => _section(
    'Job details',
    Icons.handyman_outlined,
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _kv('Service', _s(d, 'service')),
        _kv('Submitted', _fmt(_dt(d['createdAt']))),
        _kv('Sent to you', _fmt(_dt(d['updatedAt']))),
        _kv('Estimator / PM', _s(d, 'assignedToName')),
        _kv('Your role', _s(d, 'crewRole')),
        if (_desc(d).isNotEmpty) ...[
          const SizedBox(height: 6),
          const Text(
            'Description',
            style: TextStyle(color: _cMuted, fontSize: 13),
          ),
          const SizedBox(height: 4),
          Text(_desc(d), style: const TextStyle(color: _cInk, height: 1.4)),
        ],
      ],
    ),
  );

  Widget _scopeCard(Map<String, dynamic> d) => _section(
    'Scope of work',
    Icons.assignment_outlined,
    Text(
      _s(d, 'contractNote'),
      style: const TextStyle(color: _cInk, height: 1.4),
    ),
  );

  Widget _thumb(String url, {double w = 130, double h = 112}) => ClipRRect(
    borderRadius: BorderRadius.circular(14),
    child: Image.network(
      url,
      width: w,
      height: h,
      fit: BoxFit.cover,
      loadingBuilder: (_, child, p) => p == null
          ? child
          : SizedBox(
              width: w,
              height: h,
              child: const Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
      errorBuilder: (_, __, ___) => Container(
        width: w,
        height: h,
        color: _cBg,
        child: const Icon(Icons.broken_image_outlined, color: _cMuted),
      ),
    ),
  );

  Widget _photosCard(Map<String, dynamic> d) {
    final p = _photos(d);
    return _section(
      'Customer photos (${p.length})',
      Icons.photo_library_outlined,
      SizedBox(
        height: 112,
        child: ListView(
          scrollDirection: Axis.horizontal,
          children: [
            for (final u in p)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: GestureDetector(
                  onTap: () => _openImage(u),
                  child: _thumb(u),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _mediaTile(String kind, Map<String, dynamic> m, bool editable) {
    final isVideo = m['type'] == 'video';
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: () => _openMedia(m),
        child: Stack(
          children: [
            if (isVideo)
              Container(
                width: 130,
                height: 112,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  gradient: const LinearGradient(
                    colors: [Color(0xFF2B3478), _cNavy],
                  ),
                  border: Border.all(color: _cLine),
                ),
                child: const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.play_circle_fill_rounded,
                      size: 40,
                      color: Colors.white,
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Video',
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ],
                ),
              )
            else
              _thumb((m['url'] ?? '').toString()),
            if (editable)
              Positioned(
                top: 4,
                right: 4,
                child: GestureDetector(
                  onTap: () => _removeMedia(kind, m),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Colors.black54,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.close_rounded,
                      size: 16,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _mediaCard(
    Map<String, dynamic> d,
    String kind, {
    required bool editable,
  }) {
    final isBefore = kind == 'before';
    final list = _media(d, '${kind}Media');
    final uploading = _uploadingKind == kind;
    final hint = isBefore
        ? (editable
              ? 'Required: show the site as it is BEFORE work starts.'
              : 'Site condition before the work.')
        : (editable
              ? 'Required: show the finished work (AFTER).'
              : 'Finished work.');
    return _section(
      isBefore ? 'Before work (${list.length})' : 'After work (${list.length})',
      isBefore ? Icons.history_toggle_off_rounded : Icons.verified_outlined,
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(hint, style: const TextStyle(color: _cMuted, fontSize: 12.5)),
          const SizedBox(height: 10),
          if (list.isEmpty && !editable)
            const Text('No files were added.', style: TextStyle(color: _cMuted))
          else
            SizedBox(
              height: 112,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final m in list) _mediaTile(kind, m, editable),
                  if (editable)
                    GestureDetector(
                      onTap: uploading ? null : () => _addMedia(kind),
                      child: Container(
                        width: 112,
                        height: 112,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          color: _a(_cOrange, 0.06),
                          border: Border.all(color: _a(_cOrange, 0.7)),
                        ),
                        child: const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.add_a_photo_outlined,
                              color: _cOrange,
                              size: 30,
                            ),
                            SizedBox(height: 6),
                            Text(
                              'Add photo\n/ video',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: _cMuted, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          if (uploading) ...[
            const SizedBox(height: 10),
            const LinearProgressIndicator(minHeight: 3),
            const SizedBox(height: 4),
            Text(
              _uploadMsg,
              style: const TextStyle(color: _cMuted, fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }

  Widget _noteCard(String cs) => _section(
    'My work note',
    Icons.edit_note_rounded,
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _noteCtl,
          enabled: cs == 'accepted',
          minLines: 2,
          maxLines: 5,
          style: const TextStyle(color: _cInk),
          decoration: InputDecoration(
            hintText: 'Progress, materials used, issues on site...',
            hintStyle: const TextStyle(color: Color(0xFF98A2B3)),
            filled: true,
            fillColor: _cBg,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: _cLine),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: _cLine),
            ),
            disabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: _cLine),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: _cOrange),
            ),
          ),
        ),
        if (cs == 'accepted') ...[
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: OutlinedButton.icon(
              onPressed: _busy ? null : _saveNote,
              style: OutlinedButton.styleFrom(
                foregroundColor: _cNavy,
                side: const BorderSide(color: _cLine),
              ),
              icon: const Icon(Icons.save_outlined, size: 18),
              label: const Text('Save note'),
            ),
          ),
        ],
      ],
    ),
  );

  // ---------- bottom action bar (changes per stage) ----------
  Widget? _bar(Map<String, dynamic> d, String stage) {
    if (stage != 'pending' && stage != 'accepted' && stage != 'started') {
      return null;
    }
    final beforeN = _media(d, 'beforeMedia').length;
    final afterN = _media(d, 'afterMedia').length;
    final locked = _busy || _uploadingKind != null;

    Widget action;
    if (stage == 'pending') {
      action = Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: locked ? null : () => _decline(d),
              style: OutlinedButton.styleFrom(
                foregroundColor: _cRed,
                side: BorderSide(color: _a(_cRed, 0.7)),
                minimumSize: const Size.fromHeight(50),
              ),
              icon: const Icon(Icons.close_rounded),
              label: const Text('Decline'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: FilledButton.icon(
              onPressed: locked ? null : () => _accept(d),
              style: FilledButton.styleFrom(
                backgroundColor: _cOrange,
                minimumSize: const Size.fromHeight(50),
              ),
              icon: const Icon(Icons.check_rounded),
              label: const Text('Accept job'),
            ),
          ),
        ],
      );
    } else if (stage == 'accepted') {
      action = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (beforeN == 0)
            const Padding(
              padding: EdgeInsets.only(bottom: 6),
              child: Text(
                'Add a BEFORE photo / video to unlock "Start work".',
                style: TextStyle(color: _cMuted, fontSize: 12.5),
              ),
            ),
          FilledButton.icon(
            onPressed: locked || beforeN == 0 ? null : () => _start(d),
            style: FilledButton.styleFrom(
              backgroundColor: _cBlue,
              disabledBackgroundColor: _cLine,
              minimumSize: const Size.fromHeight(50),
            ),
            icon: const Icon(Icons.play_arrow_rounded),
            label: const Text('Start work'),
          ),
        ],
      );
    } else {
      action = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (afterN == 0)
            const Padding(
              padding: EdgeInsets.only(bottom: 6),
              child: Text(
                'Add an AFTER photo / video to unlock "Complete".',
                style: TextStyle(color: _cMuted, fontSize: 12.5),
              ),
            ),
          FilledButton.icon(
            onPressed: locked || afterN == 0 ? null : () => _complete(d),
            style: FilledButton.styleFrom(
              backgroundColor: _cGreen,
              foregroundColor: Colors.white,
              disabledBackgroundColor: _cLine,
              minimumSize: const Size.fromHeight(50),
            ),
            icon: const Icon(Icons.task_alt_rounded),
            label: const Text('Mark work completed'),
          ),
        ],
      );
    }

    return Material(
      color: Colors.white,
      elevation: 8,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
          child: Center(
            heightFactor: 1,

            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: action,
            ),
          ),
        ),
      ),
    );
  }
}

// import 'dart:ui';
// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
// import 'package:firebase_auth/firebase_auth.dart';
// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:firebase_storage/firebase_storage.dart';
// import 'package:image_picker/image_picker.dart';
// import 'package:url_launcher/url_launcher.dart';

// // =========================================================
// // CREW JOBS  (glass design, stage-wise flow)
// //
// // Stages (crewStatus values are unchanged, so your admin side keeps working):
// //   pending   -> crew sees the job: Accept / Decline
// //   accepted  -> crew MUST add BEFORE photos/videos, then taps "Start work"
// //                (writes crewWorkStartedAt)
// //   started   -> crew works, MUST add AFTER photos/videos + note, then "Complete"
// //   completed -> read-only, before / after shown
// //   declined
// //
// // Needed packages (pubspec.yaml):
// //   firebase_storage, image_picker, url_launcher
// //
// // Open with:
// //   Get.to(() => const CrewJobsPage());
// // =========================================================

// // ── Design tokens ───────────────────────────────────────────────────────────
// const _cOrange = Color(0xFFFF7A00);
// const _cDeep = Color(0xFF120E45);
// const _cNavy = Color(0xFF1B1464);
// const _cViolet = Color(0xFF6C4DFF);
// const _cGreen = Color(0xFF2ED47A);
// const _cRed = Color(0xFFFF6B6B);
// const _cAmber = Color(0xFFFFB020);
// const _cBlue = Color(0xFF4DA3FF);

// Color _a(Color c, double o) => c.withAlpha((o * 255).round());

// // ── Helpers ─────────────────────────────────────────────────────────────────
// bool _isTeamRole(String r) {
//   final x = r.toLowerCase().trim();
//   if (x.isEmpty) return false;
//   return x.contains('crew') ||
//       x.contains('manager') ||
//       x.contains('team') ||
//       x.contains('staff') ||
//       x.contains('worker') ||
//       x.contains('technician') ||
//       x == 'user';
// }

// String _s(Map<String, dynamic> m, String k) => (m[k] ?? '').toString().trim();

// DateTime? _dt(dynamic v) => v is Timestamp ? v.toDate() : null;

// String _fmt(DateTime? d) {
//   if (d == null) return '—';
//   const m = [
//     'Jan',
//     'Feb',
//     'Mar',
//     'Apr',
//     'May',
//     'Jun',
//     'Jul',
//     'Aug',
//     'Sep',
//     'Oct',
//     'Nov',
//     'Dec',
//   ];
//   return '${d.day} ${m[d.month - 1]} ${d.year}';
// }

// /// pending | accepted | completed | declined
// String _crewSt(Map<String, dynamic> m) {
//   final v = _s(m, 'crewStatus');
//   return v.isEmpty ? 'pending' : v;
// }

// /// pending | accepted | started | completed | declined
// String _stage(Map<String, dynamic> m) {
//   final cs = _crewSt(m);
//   if (cs == 'accepted' && _dt(m['crewWorkStartedAt']) != null) return 'started';
//   return cs;
// }

// String _customer(Map<String, dynamic> m) {
//   final a = _s(m, 'customerName');
//   return a.isNotEmpty
//       ? a
//       : (_s(m, 'customer').isNotEmpty ? _s(m, 'customer') : 'Customer');
// }

// String _desc(Map<String, dynamic> m) {
//   final a = _s(m, 'description');
//   return a.isNotEmpty ? a : _s(m, 'desc');
// }

// List<String> _photos(Map<String, dynamic> m) {
//   final p = m['photos'];
//   if (p is List) return p.map((e) => e.toString()).toList();
//   return const [];
// }

// /// before / after media: list of {url, type: image|video, path, at, by}
// List<Map<String, dynamic>> _media(Map<String, dynamic> m, String key) {
//   final p = m[key];
//   if (p is! List) return const [];
//   return [
//     for (final e in p)
//       if (e is Map) Map<String, dynamic>.from(e),
//   ];
// }

// Color _stColor(String st) {
//   switch (st) {
//     case 'accepted':
//       return _cOrange;
//     case 'started':
//       return _cBlue;
//     case 'completed':
//       return _cGreen;
//     case 'declined':
//       return _cRed;
//     default:
//       return _cAmber;
//   }
// }

// String _stLabel(String st) {
//   switch (st) {
//     case 'accepted':
//       return 'Accepted';
//     case 'started':
//       return 'In progress';
//     case 'completed':
//       return 'Completed';
//     case 'declined':
//       return 'Declined';
//     default:
//       return 'New';
//   }
// }

// // ── Glass building blocks ───────────────────────────────────────────────────
// class _Glass extends StatelessWidget {
//   const _Glass({
//     required this.child,
//     this.padding = const EdgeInsets.all(16),
//     this.radius = 22,
//     this.tint,
//   });
//   final Widget child;
//   final EdgeInsets padding;
//   final double radius;
//   final Color? tint;

//   @override
//   Widget build(BuildContext context) => ClipRRect(
//     borderRadius: BorderRadius.circular(radius),
//     child: BackdropFilter(
//       filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
//       child: Container(
//         padding: padding,
//         decoration: BoxDecoration(
//           borderRadius: BorderRadius.circular(radius),
//           gradient: LinearGradient(
//             begin: Alignment.topLeft,
//             end: Alignment.bottomRight,
//             colors: [
//               tint != null ? _a(tint!, 0.28) : const Color(0x33FFFFFF),
//               tint != null ? _a(tint!, 0.10) : const Color(0x14FFFFFF),
//             ],
//           ),
//           border: Border.all(
//             color: tint != null ? _a(tint!, 0.55) : const Color(0x40FFFFFF),
//           ),
//         ),
//         child: child,
//       ),
//     ),
//   );
// }

// class _Bg extends StatelessWidget {
//   const _Bg();

//   Widget _orb(double s, Color c, double o) => Container(
//     width: s,
//     height: s,
//     decoration: BoxDecoration(
//       shape: BoxShape.circle,
//       gradient: RadialGradient(colors: [_a(c, o), _a(c, 0)]),
//     ),
//   );

//   @override
//   Widget build(BuildContext context) => Stack(
//     fit: StackFit.expand,
//     children: [
//       const DecoratedBox(
//         decoration: BoxDecoration(
//           gradient: LinearGradient(
//             begin: Alignment.topCenter,
//             end: Alignment.bottomCenter,
//             colors: [_cDeep, _cNavy, Color(0xFF2A1B6E)],
//           ),
//         ),
//       ),
//       Positioned(top: -80, left: -60, child: _orb(300, _cOrange, 0.55)),
//       Positioned(top: 280, right: -110, child: _orb(340, _cViolet, 0.50)),
//       Positioned(bottom: -120, left: -50, child: _orb(320, _cOrange, 0.35)),
//     ],
//   );
// }

// class _GlassScaffold extends StatelessWidget {
//   const _GlassScaffold({required this.title, required this.body, this.bottom});
//   final String title;
//   final Widget body;
//   final Widget? bottom;

//   @override
//   Widget build(BuildContext context) {
//     final top = MediaQuery.of(context).padding.top + kToolbarHeight;
//     return Scaffold(
//       extendBodyBehindAppBar: true,
//       backgroundColor: _cDeep,
//       appBar: AppBar(
//         backgroundColor: Colors.transparent,
//         elevation: 0,
//         scrolledUnderElevation: 0,
//         foregroundColor: Colors.white,
//         systemOverlayStyle: SystemUiOverlayStyle.light,
//         title: Text(
//           title,
//           overflow: TextOverflow.ellipsis,
//           style: const TextStyle(fontWeight: FontWeight.w800),
//         ),
//       ),
//       body: Stack(
//         children: [
//           const Positioned.fill(child: _Bg()),
//           Padding(
//             padding: EdgeInsets.only(top: top),
//             child: body,
//           ),
//         ],
//       ),
//       bottomNavigationBar: bottom,
//     );
//   }
// }

// class _Pill extends StatelessWidget {
//   const _Pill(this.text, this.color);
//   final String text;
//   final Color color;
//   @override
//   Widget build(BuildContext context) => Container(
//     padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
//     decoration: BoxDecoration(
//       color: _a(color, 0.20),
//       borderRadius: BorderRadius.circular(20),
//       border: Border.all(color: _a(color, 0.70)),
//     ),
//     child: Text(
//       text,
//       style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 12),
//     ),
//   );
// }

// class _Message extends StatelessWidget {
//   const _Message(this.icon, this.text);
//   final IconData icon;
//   final String text;
//   @override
//   Widget build(BuildContext context) => Center(
//     child: Padding(
//       padding: const EdgeInsets.all(24),
//       child: Column(
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           Icon(icon, size: 44, color: Colors.white38),
//           const SizedBox(height: 10),
//           Text(
//             text,
//             textAlign: TextAlign.center,
//             style: const TextStyle(color: Colors.white70),
//           ),
//         ],
//       ),
//     ),
//   );
// }

// class _AskDialog extends StatefulWidget {
//   const _AskDialog({
//     required this.title,
//     required this.label,
//     required this.required,
//     required this.confirm,
//     this.initial = '',
//   });
//   final String title, label, confirm, initial;
//   final bool required;

//   @override
//   State<_AskDialog> createState() => _AskDialogState();
// }

// class _AskDialogState extends State<_AskDialog> {
//   late final TextEditingController _ctl = TextEditingController(
//     text: widget.initial,
//   );

//   @override
//   void dispose() {
//     _ctl.dispose();
//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) => AlertDialog(
//     title: Text(widget.title),
//     content: TextField(
//       controller: _ctl,
//       maxLines: 3,
//       autofocus: true,
//       decoration: InputDecoration(labelText: widget.label),
//       onChanged: (_) => setState(() {}),
//     ),
//     actions: [
//       TextButton(
//         onPressed: () => Navigator.pop(context),
//         child: const Text('Cancel'),
//       ),
//       FilledButton(
//         onPressed: (widget.required && _ctl.text.trim().isEmpty)
//             ? null
//             : () => Navigator.pop(context, _ctl.text.trim()),
//         child: Text(widget.confirm),
//       ),
//     ],
//   );
// }

// // =========================================================
// // JOB LIST
// // =========================================================
// class CrewJobsPage extends StatefulWidget {
//   const CrewJobsPage({super.key});

//   @override
//   State<CrewJobsPage> createState() => _CrewJobsPageState();
// }

// class _CrewJobsPageState extends State<CrewJobsPage> {
//   final _db = FirebaseFirestore.instance;
//   final String? _uid = FirebaseAuth.instance.currentUser?.uid;
//   late final Future<DocumentSnapshot<Map<String, dynamic>>>? _me = _uid == null
//       ? null
//       : _db.collection('users').doc(_uid).get();

//   String _tab = 'pending';

//   static const _tabs = {
//     'pending': 'New',
//     'accepted': 'Active',
//     'completed': 'Completed',
//     'declined': 'Declined',
//   };

//   @override
//   Widget build(BuildContext context) => _GlassScaffold(
//     title: 'My jobs',
//     body: _uid == null
//         ? const _Message(Icons.lock_outline, 'Please log in to see your jobs.')
//         : FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
//             future: _me,
//             builder: (_, me) {
//               if (me.hasError) {
//                 return _Message(
//                   Icons.error_outline,
//                   'Could not check your account: ${me.error}',
//                 );
//               }
//               if (!me.hasData) {
//                 return const Center(child: CircularProgressIndicator());
//               }
//               final role = _s(me.data!.data() ?? {}, 'role');
//               if (!_isTeamRole(role)) {
//                 return const _Message(
//                   Icons.block,
//                   'This area is only for crew and team members.',
//                 );
//               }
//               return _list();
//             },
//           ),
//   );

//   Widget _list() => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
//     stream: _db
//         .collection('leads')
//         .where('crewUid', isEqualTo: _uid)
//         .snapshots(),
//     builder: (_, snap) {
//       if (snap.hasError) {
//         return _Message(
//           Icons.error_outline,
//           'Could not load jobs: ${snap.error}',
//         );
//       }
//       if (!snap.hasData) {
//         return const Center(child: CircularProgressIndicator());
//       }
//       final docs = snap.data!.docs.toList()
//         ..sort((a, b) {
//           final x =
//               _dt(a.data()['updatedAt']) ??
//               _dt(a.data()['createdAt']) ??
//               DateTime(2000);
//           final y =
//               _dt(b.data()['updatedAt']) ??
//               _dt(b.data()['createdAt']) ??
//               DateTime(2000);
//           return y.compareTo(x);
//         });
//       int count(String t) => docs.where((d) => _crewSt(d.data()) == t).length;
//       final shown = docs.where((d) => _crewSt(d.data()) == _tab).toList();

//       return Column(
//         children: [
//           Padding(
//             padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
//             child: SingleChildScrollView(
//               scrollDirection: Axis.horizontal,
//               child: Row(
//                 children: [
//                   for (final e in _tabs.entries)
//                     Padding(
//                       padding: const EdgeInsets.only(right: 8),
//                       child: GestureDetector(
//                         onTap: () => setState(() => _tab = e.key),
//                         child: AnimatedContainer(
//                           duration: const Duration(milliseconds: 200),
//                           padding: const EdgeInsets.symmetric(
//                             horizontal: 16,
//                             vertical: 10,
//                           ),
//                           decoration: BoxDecoration(
//                             borderRadius: BorderRadius.circular(22),
//                             color: _tab == e.key
//                                 ? _cOrange
//                                 : const Color(0x33FFFFFF),
//                             border: Border.all(
//                               color: _tab == e.key
//                                   ? _cOrange
//                                   : const Color(0x59FFFFFF),
//                             ),
//                           ),
//                           child: Text(
//                             '${e.value} (${count(e.key)})',
//                             style: const TextStyle(
//                               fontWeight: FontWeight.w800,
//                               color: Colors.white,
//                               fontSize: 13.5,
//                             ),
//                           ),
//                         ),
//                       ),
//                     ),
//                 ],
//               ),
//             ),
//           ),
//           Expanded(
//             child: shown.isEmpty
//                 ? _Message(
//                     Icons.inbox_outlined,
//                     'No ${_tabs[_tab]!.toLowerCase()} jobs.',
//                   )
//                 : LayoutBuilder(
//                     builder: (_, box) {
//                       final wide = box.maxWidth >= 900;
//                       final inner =
//                           (box.maxWidth < 1100 ? box.maxWidth : 1100.0) - 24;
//                       final w = wide ? (inner - 12) / 2 : inner;
//                       return SingleChildScrollView(
//                         padding: const EdgeInsets.all(12),
//                         child: Center(
//                           child: ConstrainedBox(
//                             constraints: const BoxConstraints(maxWidth: 1100),
//                             child: Wrap(
//                               spacing: 12,
//                               runSpacing: 12,
//                               children: [
//                                 for (final d in shown)
//                                   SizedBox(
//                                     width: w,
//                                     child: _JobCard(d.id, d.data()),
//                                   ),
//                               ],
//                             ),
//                           ),
//                         ),
//                       );
//                     },
//                   ),
//           ),
//         ],
//       );
//     },
//   );
// }

// class _JobCard extends StatelessWidget {
//   const _JobCard(this.id, this.d);
//   final String id;
//   final Map<String, dynamic> d;

//   Widget _tag(String t, bool ok) => Container(
//     padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
//     decoration: BoxDecoration(
//       color: _a(ok ? _cGreen : Colors.white, ok ? 0.20 : 0.10),
//       borderRadius: BorderRadius.circular(10),
//     ),
//     child: Row(
//       mainAxisSize: MainAxisSize.min,
//       children: [
//         Icon(
//           ok ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
//           size: 13,
//           color: ok ? _cGreen : Colors.white54,
//         ),
//         const SizedBox(width: 4),
//         Text(
//           t,
//           style: TextStyle(
//             fontSize: 11.5,
//             color: ok ? _cGreen : Colors.white60,
//             fontWeight: FontWeight.w700,
//           ),
//         ),
//       ],
//     ),
//   );

//   @override
//   Widget build(BuildContext context) {
//     final st = _stage(d);
//     final showTags = st == 'accepted' || st == 'started' || st == 'completed';
//     return GestureDetector(
//       onTap: () => Navigator.of(
//         context,
//       ).push(MaterialPageRoute(builder: (_) => CrewJobDetailPage(leadId: id))),
//       child: _Glass(
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Row(
//               children: [
//                 Expanded(
//                   child: Text(
//                     _customer(d),
//                     maxLines: 1,
//                     overflow: TextOverflow.ellipsis,
//                     style: const TextStyle(
//                       color: Colors.white,
//                       fontWeight: FontWeight.w800,
//                       fontSize: 17,
//                     ),
//                   ),
//                 ),
//                 const SizedBox(width: 8),
//                 _Pill(_stLabel(st), _stColor(st)),
//               ],
//             ),
//             const SizedBox(height: 8),
//             if (_s(d, 'service').isNotEmpty)
//               Row(
//                 children: [
//                   const Icon(
//                     Icons.handyman_outlined,
//                     size: 16,
//                     color: _cOrange,
//                   ),
//                   const SizedBox(width: 6),
//                   Expanded(
//                     child: Text(
//                       _s(d, 'service'),
//                       style: const TextStyle(color: Colors.white),
//                     ),
//                   ),
//                 ],
//               ),
//             if (_s(d, 'address').isNotEmpty) ...[
//               const SizedBox(height: 4),
//               Row(
//                 children: [
//                   const Icon(Icons.place_outlined, size: 16, color: _cOrange),
//                   const SizedBox(width: 6),
//                   Expanded(
//                     child: Text(
//                       _s(d, 'address'),
//                       maxLines: 2,
//                       overflow: TextOverflow.ellipsis,
//                       style: const TextStyle(color: Colors.white70),
//                     ),
//                   ),
//                 ],
//               ),
//             ],
//             if (showTags) ...[
//               const SizedBox(height: 10),
//               Wrap(
//                 spacing: 6,
//                 runSpacing: 6,
//                 children: [
//                   _tag('Before', _media(d, 'beforeMedia').isNotEmpty),
//                   _tag('After', _media(d, 'afterMedia').isNotEmpty),
//                 ],
//               ),
//             ],
//             const SizedBox(height: 10),
//             Row(
//               children: [
//                 Text(
//                   'Sent ${_fmt(_dt(d['updatedAt']) ?? _dt(d['createdAt']))}',
//                   style: const TextStyle(color: Colors.white54, fontSize: 12),
//                 ),
//                 const Spacer(),
//                 const Text(
//                   'View details',
//                   style: TextStyle(
//                     color: _cOrange,
//                     fontWeight: FontWeight.w800,
//                   ),
//                 ),
//                 const Icon(Icons.chevron_right_rounded, color: _cOrange),
//               ],
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }

// // =========================================================
// // JOB DETAIL  (stage-wise: accept -> before media -> start -> after media -> complete)
// // =========================================================
// class CrewJobDetailPage extends StatefulWidget {
//   const CrewJobDetailPage({super.key, required this.leadId});
//   final String leadId;

//   @override
//   State<CrewJobDetailPage> createState() => _CrewJobDetailPageState();
// }

// class _CrewJobDetailPageState extends State<CrewJobDetailPage> {
//   final _db = FirebaseFirestore.instance;
//   final _uid = FirebaseAuth.instance.currentUser?.uid ?? '';
//   final _noteCtl = TextEditingController();
//   final _picker = ImagePicker();
//   bool _noteInit = false;
//   bool _busy = false;
//   String? _uploadingKind; // 'before' | 'after'
//   String _uploadMsg = '';

//   DocumentReference<Map<String, dynamic>> get _ref =>
//       _db.collection('leads').doc(widget.leadId);

//   @override
//   void dispose() {
//     _noteCtl.dispose();
//     super.dispose();
//   }

//   void _toast(String m, {bool error = false}) {
//     if (!mounted) return;
//     ScaffoldMessenger.of(context).showSnackBar(
//       SnackBar(
//         content: Text(m),
//         backgroundColor: error ? _cRed : _cGreen,
//         behavior: SnackBarBehavior.floating,
//       ),
//     );
//   }

//   Future<String?> _ask(
//     String title,
//     String label, {
//     required bool required,
//     String confirm = 'Submit',
//     String initial = '',
//   }) => showDialog<String>(
//     context: context,
//     builder: (_) => _AskDialog(
//       title: title,
//       label: label,
//       required: required,
//       confirm: confirm,
//       initial: initial,
//     ),
//   );

//   /// Updates the lead and writes one history entry in a single batch.
//   Future<void> _commit(
//     Map<String, dynamic> fields,
//     String action,
//     String message,
//     String done,
//   ) async {
//     setState(() => _busy = true);
//     try {
//       final batch = _db.batch();
//       batch.update(_ref, {
//         ...fields,
//         'updatedAt': FieldValue.serverTimestamp(),
//       });
//       batch.set(_ref.collection('history').doc(), {
//         'action': action,
//         'message': message,
//         'by': _uid,
//         'at': FieldValue.serverTimestamp(),
//       });
//       await batch.commit();
//       _toast(done);
//     } on FirebaseException catch (e) {
//       _toast(
//         e.code == 'permission-denied'
//             ? 'Permission denied. Ask the admin to update the Firestore rules.'
//             : (e.message ?? e.code),
//         error: true,
//       );
//     } catch (e) {
//       _toast('$e', error: true);
//     } finally {
//       if (mounted) setState(() => _busy = false);
//     }
//   }

//   String _who(Map<String, dynamic> d) =>
//       _s(d, 'crewName').isEmpty ? 'Crew' : _s(d, 'crewName');

//   // ---------- stage actions ----------
//   Future<void> _accept(Map<String, dynamic> d) async {
//     final st = _s(d, 'status');
//     await _commit(
//       {
//         'crewStatus': 'accepted',
//         'crewAcceptedAt': FieldValue.serverTimestamp(),
//         if (st == 'won' || st == 'crew_assign') 'status': 'in_progress',
//       },
//       'crew_accepted',
//       '${_who(d)} accepted the work',
//       'Job accepted. Now add BEFORE photos / video.',
//     );
//   }

//   Future<void> _decline(Map<String, dynamic> d) async {
//     final why = await _ask(
//       'Decline this job?',
//       'Reason (required)',
//       required: true,
//       confirm: 'Decline',
//     );
//     if (why == null) return;
//     await _commit(
//       {'crewStatus': 'declined', 'crewDeclineReason': why},
//       'crew_declined',
//       '${_who(d)} declined the work. $why',
//       'Job declined',
//     );
//   }

//   Future<void> _start(Map<String, dynamic> d) async {
//     if (_media(d, 'beforeMedia').isEmpty) {
//       _toast('Add at least 1 BEFORE photo or video first.', error: true);
//       return;
//     }
//     await _commit(
//       {'crewWorkStartedAt': FieldValue.serverTimestamp()},
//       'crew_started',
//       '${_who(d)} started the work (${_media(d, 'beforeMedia').length} before file(s))',
//       'Work started',
//     );
//   }

//   Future<void> _complete(Map<String, dynamic> d) async {
//     if (_media(d, 'afterMedia').isEmpty) {
//       _toast('Add at least 1 AFTER photo or video first.', error: true);
//       return;
//     }
//     final note = await _ask(
//       'Mark work completed?',
//       'Completion note (what was done)',
//       required: true,
//       confirm: 'Complete',
//       initial: _noteCtl.text.trim(),
//     );
//     if (note == null) return;
//     final st = _s(d, 'status');
//     await _commit(
//       {
//         'crewStatus': 'completed',
//         'crewCompletedAt': FieldValue.serverTimestamp(),
//         'crewNote': note,
//         if (st == 'in_progress') 'status': 'work_completed',
//       },
//       'crew_completed',
//       '${_who(d)} completed the work. $note',
//       'Work marked as completed',
//     );
//   }

//   Future<void> _saveNote() async {
//     final t = _noteCtl.text.trim();
//     if (t.isEmpty) return;
//     setState(() => _busy = true);
//     try {
//       await _ref.update({
//         'crewNote': t,
//         'updatedAt': FieldValue.serverTimestamp(),
//       });
//       _toast('Note saved');
//     } on FirebaseException catch (e) {
//       _toast(e.message ?? e.code, error: true);
//     } finally {
//       if (mounted) setState(() => _busy = false);
//     }
//   }

//   // ---------- before / after media ----------
//   Future<String?> _pickSource() => showModalBottomSheet<String>(
//     context: context,
//     backgroundColor: Colors.transparent,
//     builder: (ctx) {
//       Widget tile(IconData i, String t, String v) => ListTile(
//         leading: Icon(i, color: _cOrange),
//         title: Text(t, style: const TextStyle(color: Colors.white)),
//         onTap: () => Navigator.pop(ctx, v),
//       );
//       return SafeArea(
//         child: Padding(
//           padding: const EdgeInsets.all(12),
//           child: _Glass(
//             padding: const EdgeInsets.symmetric(vertical: 8),
//             child: Column(
//               mainAxisSize: MainAxisSize.min,
//               children: [
//                 tile(Icons.photo_camera_outlined, 'Take photo', 'photo'),
//                 tile(Icons.videocam_outlined, 'Record video', 'video'),
//                 tile(
//                   Icons.photo_library_outlined,
//                   'Photos from gallery',
//                   'gphoto',
//                 ),
//                 tile(
//                   Icons.video_library_outlined,
//                   'Video from gallery',
//                   'gvideo',
//                 ),
//               ],
//             ),
//           ),
//         ),
//       );
//     },
//   );

//   Future<void> _addMedia(String kind) async {
//     if (_uploadingKind != null) return;
//     final choice = await _pickSource();
//     if (choice == null) return;

//     List<XFile> files = [];
//     final isVideo = choice == 'video' || choice == 'gvideo';
//     try {
//       switch (choice) {
//         case 'photo':
//           final f = await _picker.pickImage(
//             source: ImageSource.camera,
//             imageQuality: 80,
//             maxWidth: 1920,
//           );
//           if (f != null) files = [f];
//           break;
//         case 'video':
//           final f = await _picker.pickVideo(
//             source: ImageSource.camera,
//             maxDuration: const Duration(minutes: 2),
//           );
//           if (f != null) files = [f];
//           break;
//         case 'gphoto':
//           files = await _picker.pickMultiImage(
//             imageQuality: 80,
//             maxWidth: 1920,
//           );
//           break;
//         case 'gvideo':
//           final f = await _picker.pickVideo(source: ImageSource.gallery);
//           if (f != null) files = [f];
//           break;
//       }
//     } catch (e) {
//       _toast('Could not open camera / gallery: $e', error: true);
//       return;
//     }
//     if (files.isEmpty || !mounted) return;

//     setState(() {
//       _uploadingKind = kind;
//       _uploadMsg = 'Uploading 1/${files.length}...';
//     });

//     final added = <Map<String, dynamic>>[];
//     try {
//       for (var i = 0; i < files.length; i++) {
//         if (mounted)
//           setState(() => _uploadMsg = 'Uploading ${i + 1}/${files.length}...');
//         final f = files[i];
//         final bytes = await f.readAsBytes();
//         final dot = f.name.lastIndexOf('.');
//         var ext = dot >= 0 ? f.name.substring(dot + 1).toLowerCase() : '';
//         if (ext.isEmpty) ext = isVideo ? 'mp4' : 'jpg';
//         final ts = DateTime.now().millisecondsSinceEpoch;
//         final path = 'leads/${widget.leadId}/$kind/${ts}_$i.$ext';
//         final sref = FirebaseStorage.instance.ref(path);
//         final ctype = isVideo
//             ? 'video/${ext == 'mov' ? 'quicktime' : ext}'
//             : 'image/${ext == 'jpg' ? 'jpeg' : ext}';
//         await sref.putData(bytes, SettableMetadata(contentType: ctype));
//         final url = await sref.getDownloadURL();
//         added.add({
//           'url': url,
//           'type': isVideo ? 'video' : 'image',
//           'path': path,
//           'at': ts,
//           'by': _uid,
//         });
//       }
//     } on FirebaseException catch (e) {
//       _toast(
//         e.code == 'unauthorized'
//             ? 'Upload not allowed. Ask the admin to update Storage rules.'
//             : (e.message ?? e.code),
//         error: true,
//       );
//     } catch (e) {
//       _toast('Upload failed: $e', error: true);
//     }

//     // Save whatever was uploaded (even if a later file failed).
//     if (added.isNotEmpty) {
//       try {
//         await _ref.update({
//           '${kind}Media': FieldValue.arrayUnion(added),
//           'updatedAt': FieldValue.serverTimestamp(),
//         });
//         _toast('${added.length} file(s) added');
//       } on FirebaseException catch (e) {
//         _toast(e.message ?? e.code, error: true);
//       }
//     }
//     if (mounted) setState(() => _uploadingKind = null);
//   }

//   Future<void> _removeMedia(String kind, Map<String, dynamic> m) async {
//     final ok = await showDialog<bool>(
//       context: context,
//       builder: (ctx) => AlertDialog(
//         title: const Text('Remove this file?'),
//         actions: [
//           TextButton(
//             onPressed: () => Navigator.pop(ctx, false),
//             child: const Text('Cancel'),
//           ),
//           FilledButton(
//             onPressed: () => Navigator.pop(ctx, true),
//             child: const Text('Remove'),
//           ),
//         ],
//       ),
//     );
//     if (ok != true) return;
//     try {
//       await _ref.update({
//         '${kind}Media': FieldValue.arrayRemove([m]),
//         'updatedAt': FieldValue.serverTimestamp(),
//       });
//       final p = (m['path'] ?? '').toString();
//       if (p.isNotEmpty) {
//         try {
//           await FirebaseStorage.instance.ref(p).delete();
//         } catch (_) {}
//       }
//     } on FirebaseException catch (e) {
//       _toast(e.message ?? e.code, error: true);
//     }
//   }

//   void _openMedia(Map<String, dynamic> m) {
//     final url = (m['url'] ?? '').toString();
//     if (url.isEmpty) return;
//     if (m['type'] == 'video') {
//       launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
//       return;
//     }
//     _openImage(url);
//   }

//   void _openImage(String url) => showDialog(
//     context: context,
//     builder: (_) => Dialog(
//       backgroundColor: Colors.black,
//       insetPadding: const EdgeInsets.all(12),
//       child: InteractiveViewer(
//         child: Image.network(
//           url,
//           errorBuilder: (_, __, ___) => const Padding(
//             padding: EdgeInsets.all(32),
//             child: Icon(Icons.broken_image_outlined, color: Colors.white54),
//           ),
//         ),
//       ),
//     ),
//   );

//   // ---------- build ----------
//   @override
//   Widget build(BuildContext context) =>
//       StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
//         stream: _ref.snapshots(),
//         builder: (_, snap) {
//           if (snap.hasError) {
//             return _GlassScaffold(
//               title: 'Job',
//               body: _Message(
//                 Icons.error_outline,
//                 'Could not open this job: ${snap.error}',
//               ),
//             );
//           }
//           if (!snap.hasData) {
//             return const _GlassScaffold(
//               title: 'Job',
//               body: Center(child: CircularProgressIndicator()),
//             );
//           }
//           final d = snap.data!.data();
//           if (d == null || _s(d, 'crewUid') != _uid) {
//             return const _GlassScaffold(
//               title: 'Job',
//               body: _Message(
//                 Icons.block,
//                 'This job is not assigned to you (any more).',
//               ),
//             );
//           }
//           if (!_noteInit) {
//             _noteInit = true;
//             _noteCtl.text = _s(d, 'crewNote');
//           }
//           final cs = _crewSt(d);
//           final stage = _stage(d);
//           return _GlassScaffold(
//             title: _customer(d),
//             bottom: _bar(d, stage),
//             body: LayoutBuilder(
//               builder: (_, box) {
//                 final wide = box.maxWidth >= 900;
//                 final cards = <Widget>[
//                   _customerCard(d),
//                   _jobCard(d),
//                   if (_s(d, 'contractNote').isNotEmpty) _scopeCard(d),
//                   if (_photos(d).isNotEmpty) _photosCard(d),
//                   if (stage == 'accepted' ||
//                       stage == 'started' ||
//                       stage == 'completed')
//                     _mediaCard(d, 'before', editable: stage == 'accepted'),
//                   if (stage == 'started' || stage == 'completed')
//                     _mediaCard(d, 'after', editable: stage == 'started'),
//                   if (cs == 'accepted' || cs == 'completed') _noteCard(cs),
//                 ];
//                 return SingleChildScrollView(
//                   padding: const EdgeInsets.all(12),
//                   child: Center(
//                     child: ConstrainedBox(
//                       constraints: BoxConstraints(maxWidth: wide ? 1100 : 760),
//                       child: Column(
//                         crossAxisAlignment: CrossAxisAlignment.stretch,
//                         children: [
//                           _banner(d, stage),
//                           const SizedBox(height: 12),
//                           _grid(cards, wide),
//                           const SizedBox(height: 24),
//                         ],
//                       ),
//                     ),
//                   ),
//                 );
//               },
//             ),
//           );
//         },
//       );

//   Widget _grid(List<Widget> items, bool wide) {
//     Widget col(List<Widget> w) => Column(
//       crossAxisAlignment: CrossAxisAlignment.stretch,
//       children: [
//         for (var i = 0; i < w.length; i++) ...[
//           if (i > 0) const SizedBox(height: 12),
//           w[i],
//         ],
//       ],
//     );
//     if (!wide || items.length < 2) return col(items);
//     final l = <Widget>[], r = <Widget>[];
//     for (var i = 0; i < items.length; i++) {
//       (i.isEven ? l : r).add(items[i]);
//     }
//     return Row(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Expanded(child: col(l)),
//         const SizedBox(width: 12),
//         Expanded(child: col(r)),
//       ],
//     );
//   }

//   // ---------- sections ----------
//   Widget _stepper(String stage) {
//     const labels = ['Assigned', 'Accepted', 'In progress', 'Completed'];
//     final idx =
//         {'pending': 0, 'accepted': 1, 'started': 2, 'completed': 3}[stage] ?? 0;
//     return Row(
//       children: [
//         for (var i = 0; i < labels.length; i++)
//           Expanded(
//             child: Column(
//               children: [
//                 Row(
//                   children: [
//                     Expanded(
//                       child: Container(
//                         height: 2,
//                         color: i == 0
//                             ? Colors.transparent
//                             : (i <= idx ? _cOrange : Colors.white24),
//                       ),
//                     ),
//                     Container(
//                       width: 26,
//                       height: 26,
//                       decoration: BoxDecoration(
//                         shape: BoxShape.circle,
//                         color: i <= idx ? _cOrange : const Color(0x26FFFFFF),
//                         border: Border.all(
//                           color: i <= idx ? _cOrange : Colors.white30,
//                         ),
//                       ),
//                       child: Icon(
//                         i < idx ? Icons.check_rounded : Icons.circle,
//                         size: i < idx ? 16 : 8,
//                         color: Colors.white,
//                       ),
//                     ),
//                     Expanded(
//                       child: Container(
//                         height: 2,
//                         color: i == labels.length - 1
//                             ? Colors.transparent
//                             : (i < idx ? _cOrange : Colors.white24),
//                       ),
//                     ),
//                   ],
//                 ),
//                 const SizedBox(height: 6),
//                 Text(
//                   labels[i],
//                   textAlign: TextAlign.center,
//                   style: TextStyle(
//                     fontSize: 11.5,
//                     fontWeight: i == idx ? FontWeight.w800 : FontWeight.w500,
//                     color: i <= idx ? Colors.white : Colors.white54,
//                   ),
//                 ),
//               ],
//             ),
//           ),
//       ],
//     );
//   }

//   Widget _banner(Map<String, dynamic> d, String stage) {
//     final c = _stColor(stage);
//     final text = switch (stage) {
//       'pending' =>
//         'This job was sent to you. Review the details, then accept or decline.',
//       'accepted' =>
//         'Accepted. Before you start, add BEFORE photos / video of the site, then tap "Start work".',
//       'started' =>
//         'Work in progress. When finished, add AFTER photos / video and mark the work completed.',
//       'completed' =>
//         'Work completed on ${_fmt(_dt(d['crewCompletedAt']))}. Thank you!',
//       _ => 'You declined this job. ${_s(d, 'crewDeclineReason')}',
//     };
//     return _Glass(
//       tint: c,
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.stretch,
//         children: [
//           Row(
//             children: [
//               Expanded(
//                 child: Text(
//                   text,
//                   style: const TextStyle(color: Colors.white, height: 1.35),
//                 ),
//               ),
//               const SizedBox(width: 10),
//               _Pill(_stLabel(stage), c),
//             ],
//           ),
//           if (stage != 'declined') ...[
//             const SizedBox(height: 16),
//             _stepper(stage),
//           ],
//         ],
//       ),
//     );
//   }

//   Widget _section(String title, IconData icon, Widget child) => _Glass(
//     child: Column(
//       crossAxisAlignment: CrossAxisAlignment.stretch,
//       children: [
//         Row(
//           children: [
//             Icon(icon, color: _cOrange, size: 20),
//             const SizedBox(width: 8),
//             Expanded(
//               child: Text(
//                 title,
//                 style: const TextStyle(
//                   color: Colors.white,
//                   fontWeight: FontWeight.w800,
//                   fontSize: 15.5,
//                 ),
//               ),
//             ),
//           ],
//         ),
//         const Divider(height: 22, color: Colors.white24),
//         child,
//       ],
//     ),
//   );

//   Widget _kv(String k, String v, {bool copy = false}) {
//     if (v.trim().isEmpty) return const SizedBox.shrink();
//     return Padding(
//       padding: const EdgeInsets.symmetric(vertical: 5),
//       child: Row(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           SizedBox(
//             width: 104,
//             child: Text(
//               k,
//               style: const TextStyle(color: Colors.white54, fontSize: 13),
//             ),
//           ),
//           Expanded(
//             child: Text(
//               v,
//               style: const TextStyle(
//                 color: Colors.white,
//                 fontWeight: FontWeight.w600,
//               ),
//             ),
//           ),
//           if (copy)
//             InkWell(
//               onTap: () {
//                 Clipboard.setData(ClipboardData(text: v));
//                 _toast('Copied');
//               },
//               child: const Padding(
//                 padding: EdgeInsets.only(left: 8),
//                 child: Icon(Icons.copy_rounded, size: 18, color: _cOrange),
//               ),
//             ),
//         ],
//       ),
//     );
//   }

//   Widget _customerCard(Map<String, dynamic> d) => _section(
//     'Customer',
//     Icons.person_outline,
//     Column(
//       children: [
//         _kv('Name', _customer(d)),
//         _kv('Phone', _s(d, 'phone'), copy: true),
//         _kv('Email', _s(d, 'email'), copy: true),
//         _kv('Address', _s(d, 'address'), copy: true),
//       ],
//     ),
//   );

//   Widget _jobCard(Map<String, dynamic> d) => _section(
//     'Job details',
//     Icons.handyman_outlined,
//     Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         _kv('Service', _s(d, 'service')),
//         _kv('Submitted', _fmt(_dt(d['createdAt']))),
//         _kv('Sent to you', _fmt(_dt(d['updatedAt']))),
//         _kv('Estimator / PM', _s(d, 'assignedToName')),
//         _kv('Your role', _s(d, 'crewRole')),
//         if (_desc(d).isNotEmpty) ...[
//           const SizedBox(height: 6),
//           const Text(
//             'Description',
//             style: TextStyle(color: Colors.white54, fontSize: 13),
//           ),
//           const SizedBox(height: 4),
//           Text(
//             _desc(d),
//             style: const TextStyle(color: Colors.white, height: 1.4),
//           ),
//         ],
//       ],
//     ),
//   );

//   Widget _scopeCard(Map<String, dynamic> d) => _section(
//     'Scope of work',
//     Icons.assignment_outlined,
//     Text(
//       _s(d, 'contractNote'),
//       style: const TextStyle(color: Colors.white, height: 1.4),
//     ),
//   );

//   Widget _thumb(String url, {double w = 130, double h = 112}) => ClipRRect(
//     borderRadius: BorderRadius.circular(14),
//     child: Image.network(
//       url,
//       width: w,
//       height: h,
//       fit: BoxFit.cover,
//       loadingBuilder: (_, child, p) => p == null
//           ? child
//           : SizedBox(
//               width: w,
//               height: h,
//               child: const Center(
//                 child: SizedBox(
//                   width: 22,
//                   height: 22,
//                   child: CircularProgressIndicator(strokeWidth: 2),
//                 ),
//               ),
//             ),
//       errorBuilder: (_, __, ___) => Container(
//         width: w,
//         height: h,
//         color: Colors.white12,
//         child: const Icon(Icons.broken_image_outlined, color: Colors.white54),
//       ),
//     ),
//   );

//   Widget _photosCard(Map<String, dynamic> d) {
//     final p = _photos(d);
//     return _section(
//       'Customer photos (${p.length})',
//       Icons.photo_library_outlined,
//       SizedBox(
//         height: 112,
//         child: ListView(
//           scrollDirection: Axis.horizontal,
//           children: [
//             for (final u in p)
//               Padding(
//                 padding: const EdgeInsets.only(right: 8),
//                 child: GestureDetector(
//                   onTap: () => _openImage(u),
//                   child: _thumb(u),
//                 ),
//               ),
//           ],
//         ),
//       ),
//     );
//   }

//   Widget _mediaTile(String kind, Map<String, dynamic> m, bool editable) {
//     final isVideo = m['type'] == 'video';
//     return Padding(
//       padding: const EdgeInsets.only(right: 8),
//       child: GestureDetector(
//         onTap: () => _openMedia(m),
//         child: Stack(
//           children: [
//             if (isVideo)
//               Container(
//                 width: 130,
//                 height: 112,
//                 decoration: BoxDecoration(
//                   borderRadius: BorderRadius.circular(14),
//                   gradient: const LinearGradient(
//                     colors: [Color(0xFF2A1B6E), Color(0xFF0E0A33)],
//                   ),
//                   border: Border.all(color: Colors.white24),
//                 ),
//                 child: const Column(
//                   mainAxisAlignment: MainAxisAlignment.center,
//                   children: [
//                     Icon(
//                       Icons.play_circle_fill_rounded,
//                       size: 40,
//                       color: Colors.white,
//                     ),
//                     SizedBox(height: 4),
//                     Text(
//                       'Video',
//                       style: TextStyle(color: Colors.white70, fontSize: 12),
//                     ),
//                   ],
//                 ),
//               )
//             else
//               _thumb((m['url'] ?? '').toString()),
//             if (editable)
//               Positioned(
//                 top: 4,
//                 right: 4,
//                 child: GestureDetector(
//                   onTap: () => _removeMedia(kind, m),
//                   child: Container(
//                     padding: const EdgeInsets.all(4),
//                     decoration: const BoxDecoration(
//                       color: Colors.black54,
//                       shape: BoxShape.circle,
//                     ),
//                     child: const Icon(
//                       Icons.close_rounded,
//                       size: 16,
//                       color: Colors.white,
//                     ),
//                   ),
//                 ),
//               ),
//           ],
//         ),
//       ),
//     );
//   }

//   Widget _mediaCard(
//     Map<String, dynamic> d,
//     String kind, {
//     required bool editable,
//   }) {
//     final isBefore = kind == 'before';
//     final list = _media(d, '${kind}Media');
//     final uploading = _uploadingKind == kind;
//     final hint = isBefore
//         ? (editable
//               ? 'Required: show the site as it is BEFORE work starts.'
//               : 'Site condition before the work.')
//         : (editable
//               ? 'Required: show the finished work (AFTER).'
//               : 'Finished work.');
//     return _section(
//       isBefore ? 'Before work (${list.length})' : 'After work (${list.length})',
//       isBefore ? Icons.history_toggle_off_rounded : Icons.verified_outlined,
//       Column(
//         crossAxisAlignment: CrossAxisAlignment.stretch,
//         children: [
//           Text(
//             hint,
//             style: const TextStyle(color: Colors.white60, fontSize: 12.5),
//           ),
//           const SizedBox(height: 10),
//           if (list.isEmpty && !editable)
//             const Text(
//               'No files were added.',
//               style: TextStyle(color: Colors.white54),
//             )
//           else
//             SizedBox(
//               height: 112,
//               child: ListView(
//                 scrollDirection: Axis.horizontal,
//                 children: [
//                   for (final m in list) _mediaTile(kind, m, editable),
//                   if (editable)
//                     GestureDetector(
//                       onTap: uploading ? null : () => _addMedia(kind),
//                       child: Container(
//                         width: 112,
//                         height: 112,
//                         decoration: BoxDecoration(
//                           borderRadius: BorderRadius.circular(14),
//                           color: const Color(0x1AFFFFFF),
//                           border: Border.all(color: _a(_cOrange, 0.7)),
//                         ),
//                         child: const Column(
//                           mainAxisAlignment: MainAxisAlignment.center,
//                           children: [
//                             Icon(
//                               Icons.add_a_photo_outlined,
//                               color: _cOrange,
//                               size: 30,
//                             ),
//                             SizedBox(height: 6),
//                             Text(
//                               'Add photo\n/ video',
//                               textAlign: TextAlign.center,
//                               style: TextStyle(
//                                 color: Colors.white70,
//                                 fontSize: 12,
//                               ),
//                             ),
//                           ],
//                         ),
//                       ),
//                     ),
//                 ],
//               ),
//             ),
//           if (uploading) ...[
//             const SizedBox(height: 10),
//             const LinearProgressIndicator(minHeight: 3),
//             const SizedBox(height: 4),
//             Text(
//               _uploadMsg,
//               style: const TextStyle(color: Colors.white70, fontSize: 12),
//             ),
//           ],
//         ],
//       ),
//     );
//   }

//   Widget _noteCard(String cs) => _section(
//     'My work note',
//     Icons.edit_note_rounded,
//     Column(
//       crossAxisAlignment: CrossAxisAlignment.stretch,
//       children: [
//         TextField(
//           controller: _noteCtl,
//           enabled: cs == 'accepted',
//           minLines: 2,
//           maxLines: 5,
//           style: const TextStyle(color: Colors.white),
//           decoration: InputDecoration(
//             hintText: 'Progress, materials used, issues on site...',
//             hintStyle: const TextStyle(color: Colors.white38),
//             filled: true,
//             fillColor: const Color(0x14FFFFFF),
//             border: OutlineInputBorder(
//               borderRadius: BorderRadius.circular(14),
//               borderSide: const BorderSide(color: Colors.white24),
//             ),
//             enabledBorder: OutlineInputBorder(
//               borderRadius: BorderRadius.circular(14),
//               borderSide: const BorderSide(color: Colors.white24),
//             ),
//             disabledBorder: OutlineInputBorder(
//               borderRadius: BorderRadius.circular(14),
//               borderSide: const BorderSide(color: Colors.white12),
//             ),
//             focusedBorder: OutlineInputBorder(
//               borderRadius: BorderRadius.circular(14),
//               borderSide: const BorderSide(color: _cOrange),
//             ),
//           ),
//         ),
//         if (cs == 'accepted') ...[
//           const SizedBox(height: 8),
//           Align(
//             alignment: Alignment.centerRight,
//             child: OutlinedButton.icon(
//               onPressed: _busy ? null : _saveNote,
//               style: OutlinedButton.styleFrom(
//                 foregroundColor: Colors.white,
//                 side: const BorderSide(color: Colors.white38),
//               ),
//               icon: const Icon(Icons.save_outlined, size: 18),
//               label: const Text('Save note'),
//             ),
//           ),
//         ],
//       ],
//     ),
//   );

//   // ---------- bottom action bar (changes per stage) ----------
//   Widget? _bar(Map<String, dynamic> d, String stage) {
//     if (stage != 'pending' && stage != 'accepted' && stage != 'started') {
//       return null;
//     }
//     final beforeN = _media(d, 'beforeMedia').length;
//     final afterN = _media(d, 'afterMedia').length;
//     final locked = _busy || _uploadingKind != null;

//     Widget action;
//     if (stage == 'pending') {
//       action = Row(
//         children: [
//           Expanded(
//             child: OutlinedButton.icon(
//               onPressed: locked ? null : () => _decline(d),
//               style: OutlinedButton.styleFrom(
//                 foregroundColor: _cRed,
//                 side: BorderSide(color: _a(_cRed, 0.7)),
//                 minimumSize: const Size.fromHeight(50),
//               ),
//               icon: const Icon(Icons.close_rounded),
//               label: const Text('Decline'),
//             ),
//           ),
//           const SizedBox(width: 12),
//           Expanded(
//             flex: 2,
//             child: FilledButton.icon(
//               onPressed: locked ? null : () => _accept(d),
//               style: FilledButton.styleFrom(
//                 backgroundColor: _cOrange,
//                 minimumSize: const Size.fromHeight(50),
//               ),
//               icon: const Icon(Icons.check_rounded),
//               label: const Text('Accept job'),
//             ),
//           ),
//         ],
//       );
//     } else if (stage == 'accepted') {
//       action = Column(
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           if (beforeN == 0)
//             const Padding(
//               padding: EdgeInsets.only(bottom: 6),
//               child: Text(
//                 'Add a BEFORE photo / video to unlock "Start work".',
//                 style: TextStyle(color: Colors.white70, fontSize: 12.5),
//               ),
//             ),
//           FilledButton.icon(
//             onPressed: locked || beforeN == 0 ? null : () => _start(d),
//             style: FilledButton.styleFrom(
//               backgroundColor: _cBlue,
//               disabledBackgroundColor: const Color(0x26FFFFFF),
//               minimumSize: const Size.fromHeight(50),
//             ),
//             icon: const Icon(Icons.play_arrow_rounded),
//             label: const Text('Start work'),
//           ),
//         ],
//       );
//     } else {
//       action = Column(
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           if (afterN == 0)
//             const Padding(
//               padding: EdgeInsets.only(bottom: 6),
//               child: Text(
//                 'Add an AFTER photo / video to unlock "Complete".',
//                 style: TextStyle(color: Colors.white70, fontSize: 12.5),
//               ),
//             ),
//           FilledButton.icon(
//             onPressed: locked || afterN == 0 ? null : () => _complete(d),
//             style: FilledButton.styleFrom(
//               backgroundColor: _cGreen,
//               foregroundColor: Colors.black,
//               disabledBackgroundColor: const Color(0x26FFFFFF),
//               minimumSize: const Size.fromHeight(50),
//             ),
//             icon: const Icon(Icons.task_alt_rounded),
//             label: const Text('Mark work completed'),
//           ),
//         ],
//       );
//     }

//     return SafeArea(
//       child: Padding(
//         padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
//         child: Center(
//           heightFactor: 1,
//           child: ConstrainedBox(
//             constraints: const BoxConstraints(maxWidth: 760),
//             child: _Glass(
//               padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
//               child: action,
//             ),
//           ),
//         ),
//       ),
//     );
//   }
// }

// // import 'package:flutter/material.dart';
// // import 'package:flutter/services.dart';
// // import 'package:firebase_auth/firebase_auth.dart';
// // import 'package:cloud_firestore/cloud_firestore.dart';

// // // =========================================================
// // // CREW JOBS  (only for crew / manager / team members)
// // // Shows ONLY the leads assigned to the logged-in user (crewUid == uid).
// // //
// // // Open it from your crew / manager home with:
// // //   Get.to(() => const CrewJobsPage());
// // //   or Navigator.push(context, MaterialPageRoute(builder: (_) => const CrewJobsPage()));
// // // =========================================================

// // // ── Design tokens (same brand colours as login / register) ──────────────────
// // const _cOrange = Color(0xFFFF7A00);
// // const _cNavy = Color(0xFF1B1464);
// // const _cPeach = Color(0xFFFFE3C7);
// // const _cCream = Color(0xFFFFF7EE);
// // const _cGreen = Color(0xFF2E9E5B);
// // const _cRed = Color(0xFFD64545);
// // const _cAmber = Color(0xFFE59A00);

// // // ── Helpers ─────────────────────────────────────────────────────────────────
// // bool _isTeamRole(String r) {
// //   final x = r.toLowerCase().trim();
// //   if (x.isEmpty) return false;
// //   return x.contains('crew') ||
// //       x.contains('manager') ||
// //       x.contains('team') ||
// //       x.contains('staff') ||
// //       x.contains('worker') ||
// //       x.contains('technician') ||
// //       x == 'user';
// // }

// // String _s(Map<String, dynamic> m, String k) => (m[k] ?? '').toString().trim();

// // DateTime? _dt(dynamic v) => v is Timestamp ? v.toDate() : null;

// // String _fmt(DateTime? d) {
// //   if (d == null) return '—';
// //   const m = [
// //     'Jan',
// //     'Feb',
// //     'Mar',
// //     'Apr',
// //     'May',
// //     'Jun',
// //     'Jul',
// //     'Aug',
// //     'Sep',
// //     'Oct',
// //     'Nov',
// //     'Dec',
// //   ];
// //   return '${d.day} ${m[d.month - 1]} ${d.year}';
// // }

// // /// pending | accepted | completed | declined
// // String _crewSt(Map<String, dynamic> m) {
// //   final v = _s(m, 'crewStatus');
// //   return v.isEmpty ? 'pending' : v;
// // }

// // String _customer(Map<String, dynamic> m) {
// //   final a = _s(m, 'customerName');
// //   return a.isNotEmpty
// //       ? a
// //       : (_s(m, 'customer').isNotEmpty ? _s(m, 'customer') : 'Customer');
// // }

// // String _desc(Map<String, dynamic> m) {
// //   final a = _s(m, 'description');
// //   return a.isNotEmpty ? a : _s(m, 'desc');
// // }

// // List<String> _photos(Map<String, dynamic> m) {
// //   final p = m['photos'];
// //   if (p is List) return p.map((e) => e.toString()).toList();
// //   return const [];
// // }

// // Color _stColor(String st) {
// //   switch (st) {
// //     case 'accepted':
// //       return _cOrange;
// //     case 'completed':
// //       return _cGreen;
// //     case 'declined':
// //       return _cRed;
// //     default:
// //       return _cAmber;
// //   }
// // }

// // String _stLabel(String st) {
// //   switch (st) {
// //     case 'accepted':
// //       return 'In progress';
// //     case 'completed':
// //       return 'Completed';
// //     case 'declined':
// //       return 'Declined';
// //     default:
// //       return 'New - awaiting you';
// //   }
// // }

// // class _Pill extends StatelessWidget {
// //   const _Pill(this.text, this.color);
// //   final String text;
// //   final Color color;
// //   @override
// //   Widget build(BuildContext context) => Container(
// //     padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
// //     decoration: BoxDecoration(
// //       color: color.withOpacity(0.14),
// //       borderRadius: BorderRadius.circular(20),
// //       border: Border.all(color: color.withOpacity(0.5)),
// //     ),
// //     child: Text(
// //       text,
// //       style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 12),
// //     ),
// //   );
// // }

// // // =========================================================
// // // JOB LIST
// // // =========================================================
// // class CrewJobsPage extends StatefulWidget {
// //   const CrewJobsPage({super.key});

// //   @override
// //   State<CrewJobsPage> createState() => _CrewJobsPageState();
// // }

// // class _CrewJobsPageState extends State<CrewJobsPage> {
// //   final _db = FirebaseFirestore.instance;
// //   final String? _uid = FirebaseAuth.instance.currentUser?.uid;
// //   late final Future<DocumentSnapshot<Map<String, dynamic>>>? _me = _uid == null
// //       ? null
// //       : _db.collection('users').doc(_uid).get();

// //   String _tab = 'pending';

// //   static const _tabs = {
// //     'pending': 'New',
// //     'accepted': 'Active',
// //     'completed': 'Completed',
// //     'declined': 'Declined',
// //   };

// //   @override
// //   Widget build(BuildContext context) => Scaffold(
// //     backgroundColor: _cCream,
// //     appBar: AppBar(
// //       backgroundColor: _cNavy,
// //       foregroundColor: Colors.white,
// //       title: const Text(
// //         'My jobs',
// //         style: TextStyle(fontWeight: FontWeight.w800),
// //       ),
// //     ),
// //     body: _uid == null
// //         ? const _Message(Icons.lock_outline, 'Please log in to see your jobs.')
// //         : FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
// //             future: _me,
// //             builder: (_, me) {
// //               if (me.hasError) {
// //                 return _Message(
// //                   Icons.error_outline,
// //                   'Could not check your account: ${me.error}',
// //                 );
// //               }
// //               if (!me.hasData) {
// //                 return const Center(child: CircularProgressIndicator());
// //               }
// //               final role = _s(me.data!.data() ?? {}, 'role');
// //               if (!_isTeamRole(role)) {
// //                 return const _Message(
// //                   Icons.block,
// //                   'This area is only for crew and team members.',
// //                 );
// //               }
// //               return _list();
// //             },
// //           ),
// //   );

// //   Widget _list() => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
// //     // Only the jobs sent to ME.
// //     stream: _db
// //         .collection('leads')
// //         .where('crewUid', isEqualTo: _uid)
// //         .snapshots(),
// //     builder: (_, snap) {
// //       if (snap.hasError) {
// //         return _Message(
// //           Icons.error_outline,
// //           'Could not load jobs: ${snap.error}',
// //         );
// //       }
// //       if (!snap.hasData) {
// //         return const Center(child: CircularProgressIndicator());
// //       }
// //       final docs = snap.data!.docs.toList()
// //         ..sort((a, b) {
// //           final x =
// //               _dt(a.data()['updatedAt']) ??
// //               _dt(a.data()['createdAt']) ??
// //               DateTime(2000);
// //           final y =
// //               _dt(b.data()['updatedAt']) ??
// //               _dt(b.data()['createdAt']) ??
// //               DateTime(2000);
// //           return y.compareTo(x);
// //         });
// //       int count(String t) => docs.where((d) => _crewSt(d.data()) == t).length;
// //       final shown = docs.where((d) => _crewSt(d.data()) == _tab).toList();

// //       return Column(
// //         children: [
// //           Padding(
// //             padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
// //             child: SingleChildScrollView(
// //               scrollDirection: Axis.horizontal,
// //               child: Row(
// //                 children: [
// //                   for (final e in _tabs.entries)
// //                     Padding(
// //                       padding: const EdgeInsets.only(right: 8),
// //                       child: ChoiceChip(
// //                         label: Text('${e.value} (${count(e.key)})'),
// //                         selected: _tab == e.key,
// //                         selectedColor: _cOrange,
// //                         labelStyle: TextStyle(
// //                           fontWeight: FontWeight.w700,
// //                           color: _tab == e.key ? Colors.white : _cNavy,
// //                         ),
// //                         onSelected: (_) => setState(() => _tab = e.key),
// //                       ),
// //                     ),
// //                 ],
// //               ),
// //             ),
// //           ),
// //           Expanded(
// //             child: shown.isEmpty
// //                 ? _Message(
// //                     Icons.inbox_outlined,
// //                     'No ${_tabs[_tab]!.toLowerCase()} jobs.',
// //                   )
// //                 : LayoutBuilder(
// //                     builder: (_, box) {
// //                       final wide = box.maxWidth >= 900;
// //                       final w = wide
// //                           ? (box.maxWidth - 12 * 3) / 2
// //                           : box.maxWidth - 24;
// //                       return SingleChildScrollView(
// //                         padding: const EdgeInsets.all(12),
// //                         child: Center(
// //                           child: ConstrainedBox(
// //                             constraints: const BoxConstraints(maxWidth: 1100),
// //                             child: Wrap(
// //                               spacing: 12,
// //                               runSpacing: 12,
// //                               children: [
// //                                 for (final d in shown)
// //                                   SizedBox(
// //                                     width: wide
// //                                         ? (box.maxWidth.clamp(0.0, 1100.0) -
// //                                                   24 -
// //                                                   12) /
// //                                               2
// //                                         : w,
// //                                     child: _JobCard(d.id, d.data()),
// //                                   ),
// //                               ],
// //                             ),
// //                           ),
// //                         ),
// //                       );
// //                     },
// //                   ),
// //           ),
// //         ],
// //       );
// //     },
// //   );
// // }

// // class _JobCard extends StatelessWidget {
// //   const _JobCard(this.id, this.d);
// //   final String id;
// //   final Map<String, dynamic> d;

// //   @override
// //   Widget build(BuildContext context) {
// //     final st = _crewSt(d);
// //     return Material(
// //       color: Colors.white,
// //       borderRadius: BorderRadius.circular(20),
// //       elevation: 1,
// //       shadowColor: Colors.black12,
// //       child: InkWell(
// //         borderRadius: BorderRadius.circular(20),
// //         onTap: () => Navigator.of(context).push(
// //           MaterialPageRoute(builder: (_) => CrewJobDetailPage(leadId: id)),
// //         ),
// //         child: Padding(
// //           padding: const EdgeInsets.all(16),
// //           child: Column(
// //             crossAxisAlignment: CrossAxisAlignment.start,
// //             children: [
// //               Row(
// //                 children: [
// //                   Expanded(
// //                     child: Text(
// //                       _customer(d),
// //                       maxLines: 1,
// //                       overflow: TextOverflow.ellipsis,
// //                       style: const TextStyle(
// //                         color: _cNavy,
// //                         fontWeight: FontWeight.w800,
// //                         fontSize: 17,
// //                       ),
// //                     ),
// //                   ),
// //                   const SizedBox(width: 8),
// //                   _Pill(_stLabel(st), _stColor(st)),
// //                 ],
// //               ),
// //               const SizedBox(height: 8),
// //               if (_s(d, 'service').isNotEmpty)
// //                 Row(
// //                   children: [
// //                     const Icon(
// //                       Icons.handyman_outlined,
// //                       size: 16,
// //                       color: _cOrange,
// //                     ),
// //                     const SizedBox(width: 6),
// //                     Expanded(
// //                       child: Text(
// //                         _s(d, 'service'),
// //                         style: const TextStyle(color: Colors.black87),
// //                       ),
// //                     ),
// //                   ],
// //                 ),
// //               if (_s(d, 'address').isNotEmpty) ...[
// //                 const SizedBox(height: 4),
// //                 Row(
// //                   children: [
// //                     const Icon(Icons.place_outlined, size: 16, color: _cOrange),
// //                     const SizedBox(width: 6),
// //                     Expanded(
// //                       child: Text(
// //                         _s(d, 'address'),
// //                         maxLines: 2,
// //                         overflow: TextOverflow.ellipsis,
// //                         style: const TextStyle(color: Colors.black54),
// //                       ),
// //                     ),
// //                   ],
// //                 ),
// //               ],
// //               const SizedBox(height: 10),
// //               Row(
// //                 children: [
// //                   Text(
// //                     'Sent ${_fmt(_dt(d['updatedAt']) ?? _dt(d['createdAt']))}',
// //                     style: const TextStyle(color: Colors.black45, fontSize: 12),
// //                   ),
// //                   const Spacer(),
// //                   const Text(
// //                     'View details',
// //                     style: TextStyle(
// //                       color: _cOrange,
// //                       fontWeight: FontWeight.w800,
// //                     ),
// //                   ),
// //                   const Icon(Icons.chevron_right_rounded, color: _cOrange),
// //                 ],
// //               ),
// //             ],
// //           ),
// //         ),
// //       ),
// //     );
// //   }
// // }

// // class _Message extends StatelessWidget {
// //   const _Message(this.icon, this.text);
// //   final IconData icon;
// //   final String text;
// //   @override
// //   Widget build(BuildContext context) => Center(
// //     child: Padding(
// //       padding: const EdgeInsets.all(24),
// //       child: Column(
// //         mainAxisSize: MainAxisSize.min,
// //         children: [
// //           Icon(icon, size: 44, color: Colors.black26),
// //           const SizedBox(height: 10),
// //           Text(
// //             text,
// //             textAlign: TextAlign.center,
// //             style: const TextStyle(color: Colors.black54),
// //           ),
// //         ],
// //       ),
// //     ),
// //   );
// // }

// // // =========================================================
// // // JOB DETAIL  (full project + job details, accept / complete)
// // // =========================================================
// // class CrewJobDetailPage extends StatefulWidget {
// //   const CrewJobDetailPage({super.key, required this.leadId});
// //   final String leadId;

// //   @override
// //   State<CrewJobDetailPage> createState() => _CrewJobDetailPageState();
// // }

// // class _CrewJobDetailPageState extends State<CrewJobDetailPage> {
// //   final _db = FirebaseFirestore.instance;
// //   final _uid = FirebaseAuth.instance.currentUser?.uid ?? '';
// //   final _noteCtl = TextEditingController();
// //   bool _noteInit = false;
// //   bool _busy = false;

// //   DocumentReference<Map<String, dynamic>> get _ref =>
// //       _db.collection('leads').doc(widget.leadId);

// //   @override
// //   void dispose() {
// //     _noteCtl.dispose();
// //     super.dispose();
// //   }

// //   void _toast(String m, {bool error = false}) {
// //     if (!mounted) return;
// //     ScaffoldMessenger.of(context).showSnackBar(
// //       SnackBar(content: Text(m), backgroundColor: error ? _cRed : _cGreen),
// //     );
// //   }

// //   Future<String?> _ask(
// //     String title,
// //     String label, {
// //     required bool required,
// //     String confirm = 'Submit',
// //   }) async {
// //     final ctl = TextEditingController();
// //     return showDialog<String>(
// //       context: context,
// //       builder: (d) => StatefulBuilder(
// //         builder: (d, set) => AlertDialog(
// //           title: Text(title),
// //           content: TextField(
// //             controller: ctl,
// //             maxLines: 3,
// //             autofocus: true,
// //             decoration: InputDecoration(labelText: label),
// //             onChanged: (_) => set(() {}),
// //           ),
// //           actions: [
// //             TextButton(
// //               onPressed: () => Navigator.pop(d),
// //               child: const Text('Cancel'),
// //             ),
// //             FilledButton(
// //               onPressed: (required && ctl.text.trim().isEmpty)
// //                   ? null
// //                   : () => Navigator.pop(d, ctl.text.trim()),
// //               child: Text(confirm),
// //             ),
// //           ],
// //         ),
// //       ),
// //     );
// //   }

// //   /// Updates the lead and writes one history entry in a single batch.
// //   Future<void> _commit(
// //     Map<String, dynamic> fields,
// //     String action,
// //     String message,
// //     String done,
// //   ) async {
// //     setState(() => _busy = true);
// //     try {
// //       final batch = _db.batch();
// //       batch.update(_ref, {
// //         ...fields,
// //         'updatedAt': FieldValue.serverTimestamp(),
// //       });
// //       batch.set(_ref.collection('history').doc(), {
// //         'action': action,
// //         'message': message,
// //         'by': _uid,
// //         'at': FieldValue.serverTimestamp(),
// //       });
// //       await batch.commit();
// //       _toast(done);
// //     } on FirebaseException catch (e) {
// //       _toast(
// //         e.code == 'permission-denied'
// //             ? 'Permission denied. Ask the admin to update the Firestore rules.'
// //             : (e.message ?? e.code),
// //         error: true,
// //       );
// //     } catch (e) {
// //       _toast('$e', error: true);
// //     } finally {
// //       if (mounted) setState(() => _busy = false);
// //     }
// //   }

// //   Future<void> _accept(Map<String, dynamic> d) async {
// //     final st = _s(d, 'status');
// //     final who = _s(d, 'crewName').isEmpty ? 'Crew' : _s(d, 'crewName');
// //     await _commit(
// //       {
// //         'crewStatus': 'accepted',
// //         'crewAcceptedAt': FieldValue.serverTimestamp(),
// //         // Admin pipeline moves to "Work in progress" automatically.
// //         if (st == 'won' || st == 'crew_assign') 'status': 'in_progress',
// //       },
// //       'crew_accepted',
// //       '$who accepted the work',
// //       'Job accepted',
// //     );
// //   }

// //   Future<void> _decline(Map<String, dynamic> d) async {
// //     final why = await _ask(
// //       'Decline this job?',
// //       'Reason (required)',
// //       required: true,
// //       confirm: 'Decline',
// //     );
// //     if (why == null) return;
// //     final who = _s(d, 'crewName').isEmpty ? 'Crew' : _s(d, 'crewName');
// //     await _commit(
// //       {'crewStatus': 'declined', 'crewDeclineReason': why},
// //       'crew_declined',
// //       '$who declined the work. $why',
// //       'Job declined',
// //     );
// //   }

// //   Future<void> _complete(Map<String, dynamic> d) async {
// //     final note = await _ask(
// //       'Mark work completed?',
// //       'Completion note (what was done)',
// //       required: true,
// //       confirm: 'Complete',
// //     );
// //     if (note == null) return;
// //     final st = _s(d, 'status');
// //     final who = _s(d, 'crewName').isEmpty ? 'Crew' : _s(d, 'crewName');
// //     await _commit(
// //       {
// //         'crewStatus': 'completed',
// //         'crewCompletedAt': FieldValue.serverTimestamp(),
// //         'crewNote': note,
// //         // Admin pipeline moves to "Work completed" automatically.
// //         if (st == 'in_progress') 'status': 'work_completed',
// //       },
// //       'crew_completed',
// //       '$who completed the work. $note',
// //       'Work marked as completed',
// //     );
// //   }

// //   Future<void> _saveNote() async {
// //     final t = _noteCtl.text.trim();
// //     if (t.isEmpty) return;
// //     setState(() => _busy = true);
// //     try {
// //       await _ref.update({
// //         'crewNote': t,
// //         'updatedAt': FieldValue.serverTimestamp(),
// //       });
// //       _toast('Note saved');
// //     } on FirebaseException catch (e) {
// //       _toast(e.message ?? e.code, error: true);
// //     } finally {
// //       if (mounted) setState(() => _busy = false);
// //     }
// //   }

// //   @override
// //   Widget build(BuildContext context) =>
// //       StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
// //         stream: _ref.snapshots(),
// //         builder: (_, snap) {
// //           if (snap.hasError) {
// //             return Scaffold(
// //               appBar: AppBar(backgroundColor: _cNavy),
// //               body: _Message(
// //                 Icons.error_outline,
// //                 'Could not open this job: ${snap.error}',
// //               ),
// //             );
// //           }
// //           if (!snap.hasData) {
// //             return Scaffold(
// //               appBar: AppBar(backgroundColor: _cNavy),
// //               body: const Center(child: CircularProgressIndicator()),
// //             );
// //           }
// //           final d = snap.data!.data();
// //           if (d == null || _s(d, 'crewUid') != _uid) {
// //             return Scaffold(
// //               appBar: AppBar(backgroundColor: _cNavy),
// //               body: const _Message(
// //                 Icons.block,
// //                 'This job is not assigned to you (any more).',
// //               ),
// //             );
// //           }
// //           if (!_noteInit) {
// //             _noteInit = true;
// //             _noteCtl.text = _s(d, 'crewNote');
// //           }
// //           final cs = _crewSt(d);
// //           return Scaffold(
// //             backgroundColor: _cCream,
// //             appBar: AppBar(
// //               backgroundColor: _cNavy,
// //               foregroundColor: Colors.white,
// //               title: Text(
// //                 _customer(d),
// //                 overflow: TextOverflow.ellipsis,
// //                 style: const TextStyle(fontWeight: FontWeight.w800),
// //               ),
// //             ),
// //             body: LayoutBuilder(
// //               builder: (_, box) {
// //                 final wide = box.maxWidth >= 900;
// //                 final cards = <Widget>[
// //                   _customerCard(d),
// //                   _jobCard(d),
// //                   if (_s(d, 'contractNote').isNotEmpty) _scopeCard(d),
// //                   if (_photos(d).isNotEmpty) _photosCard(d),
// //                   if (cs == 'accepted' || cs == 'completed') _noteCard(cs),
// //                 ];
// //                 return SingleChildScrollView(
// //                   padding: const EdgeInsets.all(12),
// //                   child: Center(
// //                     child: ConstrainedBox(
// //                       constraints: BoxConstraints(maxWidth: wide ? 1100 : 760),
// //                       child: Column(
// //                         crossAxisAlignment: CrossAxisAlignment.stretch,
// //                         children: [
// //                           _banner(d, cs),
// //                           const SizedBox(height: 12),
// //                           _grid(cards, wide),
// //                           const SizedBox(height: 24),
// //                         ],
// //                       ),
// //                     ),
// //                   ),
// //                 );
// //               },
// //             ),
// //             bottomNavigationBar: _bar(d, cs),
// //           );
// //         },
// //       );

// //   Widget _grid(List<Widget> items, bool wide) {
// //     Widget col(List<Widget> w) => Column(
// //       crossAxisAlignment: CrossAxisAlignment.stretch,
// //       children: [
// //         for (var i = 0; i < w.length; i++) ...[
// //           if (i > 0) const SizedBox(height: 12),
// //           w[i],
// //         ],
// //       ],
// //     );
// //     if (!wide || items.length < 2) return col(items);
// //     final l = <Widget>[], r = <Widget>[];
// //     for (var i = 0; i < items.length; i++) {
// //       (i.isEven ? l : r).add(items[i]);
// //     }
// //     return Row(
// //       crossAxisAlignment: CrossAxisAlignment.start,
// //       children: [
// //         Expanded(child: col(l)),
// //         const SizedBox(width: 12),
// //         Expanded(child: col(r)),
// //       ],
// //     );
// //   }

// //   // ---------- sections ----------
// //   Widget _banner(Map<String, dynamic> d, String cs) {
// //     final c = _stColor(cs);
// //     final text = cs == 'pending'
// //         ? 'This job was sent to you. Review the details and accept or decline.'
// //         : cs == 'accepted'
// //         ? 'You accepted this job. Mark it completed when the work is done.'
// //         : cs == 'completed'
// //         ? 'Work completed on ${_fmt(_dt(d['crewCompletedAt']))}. Thank you!'
// //         : 'You declined this job. ${_s(d, 'crewDeclineReason')}';
// //     return Container(
// //       padding: const EdgeInsets.all(16),
// //       decoration: BoxDecoration(
// //         color: c.withOpacity(0.10),
// //         borderRadius: BorderRadius.circular(18),
// //         border: Border.all(color: c.withOpacity(0.45)),
// //       ),
// //       child: Row(
// //         children: [
// //           Expanded(
// //             child: Text(
// //               text,
// //               style: const TextStyle(color: Colors.black87, height: 1.35),
// //             ),
// //           ),
// //           const SizedBox(width: 10),
// //           _Pill(_stLabel(cs), c),
// //         ],
// //       ),
// //     );
// //   }

// //   Widget _section(String title, IconData icon, Widget child) => Container(
// //     padding: const EdgeInsets.all(16),
// //     decoration: BoxDecoration(
// //       color: Colors.white,
// //       borderRadius: BorderRadius.circular(20),
// //       boxShadow: const [
// //         BoxShadow(
// //           color: Color(0x14000000),
// //           blurRadius: 10,
// //           offset: Offset(0, 4),
// //         ),
// //       ],
// //     ),
// //     child: Column(
// //       crossAxisAlignment: CrossAxisAlignment.stretch,
// //       children: [
// //         Row(
// //           children: [
// //             Icon(icon, color: _cOrange, size: 20),
// //             const SizedBox(width: 8),
// //             Text(
// //               title,
// //               style: const TextStyle(
// //                 color: _cNavy,
// //                 fontWeight: FontWeight.w800,
// //                 fontSize: 15.5,
// //               ),
// //             ),
// //           ],
// //         ),
// //         const Divider(height: 22),
// //         child,
// //       ],
// //     ),
// //   );

// //   Widget _kv(String k, String v, {bool copy = false}) {
// //     if (v.trim().isEmpty) return const SizedBox.shrink();
// //     return Padding(
// //       padding: const EdgeInsets.symmetric(vertical: 5),
// //       child: Row(
// //         crossAxisAlignment: CrossAxisAlignment.start,
// //         children: [
// //           SizedBox(
// //             width: 104,
// //             child: Text(
// //               k,
// //               style: const TextStyle(color: Colors.black45, fontSize: 13),
// //             ),
// //           ),
// //           Expanded(
// //             child: Text(
// //               v,
// //               style: const TextStyle(
// //                 color: Colors.black87,
// //                 fontWeight: FontWeight.w600,
// //               ),
// //             ),
// //           ),
// //           if (copy)
// //             InkWell(
// //               onTap: () {
// //                 Clipboard.setData(ClipboardData(text: v));
// //                 _toast('Copied');
// //               },
// //               child: const Padding(
// //                 padding: EdgeInsets.only(left: 8),
// //                 child: Icon(Icons.copy_rounded, size: 18, color: _cOrange),
// //               ),
// //             ),
// //         ],
// //       ),
// //     );
// //   }

// //   Widget _customerCard(Map<String, dynamic> d) => _section(
// //     'Customer',
// //     Icons.person_outline,
// //     Column(
// //       children: [
// //         _kv('Name', _customer(d)),
// //         _kv('Phone', _s(d, 'phone'), copy: true),
// //         _kv('Email', _s(d, 'email'), copy: true),
// //         _kv('Address', _s(d, 'address'), copy: true),
// //       ],
// //     ),
// //   );

// //   Widget _jobCard(Map<String, dynamic> d) => _section(
// //     'Job details',
// //     Icons.handyman_outlined,
// //     Column(
// //       crossAxisAlignment: CrossAxisAlignment.start,
// //       children: [
// //         _kv('Service', _s(d, 'service')),
// //         _kv('Submitted', _fmt(_dt(d['createdAt']))),
// //         _kv('Sent to you', _fmt(_dt(d['updatedAt']))),
// //         _kv('Estimator / PM', _s(d, 'assignedToName')),
// //         _kv('Your role', _s(d, 'crewRole')),
// //         if (_desc(d).isNotEmpty) ...[
// //           const SizedBox(height: 6),
// //           const Text(
// //             'Description',
// //             style: TextStyle(color: Colors.black45, fontSize: 13),
// //           ),
// //           const SizedBox(height: 4),
// //           Text(
// //             _desc(d),
// //             style: const TextStyle(color: Colors.black87, height: 1.4),
// //           ),
// //         ],
// //       ],
// //     ),
// //   );

// //   Widget _scopeCard(Map<String, dynamic> d) => _section(
// //     'Scope of work',
// //     Icons.assignment_outlined,
// //     Text(
// //       _s(d, 'contractNote'),
// //       style: const TextStyle(color: Colors.black87, height: 1.4),
// //     ),
// //   );

// //   Widget _photosCard(Map<String, dynamic> d) {
// //     final p = _photos(d);
// //     return _section(
// //       'Photos (${p.length})',
// //       Icons.photo_library_outlined,
// //       SizedBox(
// //         height: 120,
// //         child: ListView(
// //           scrollDirection: Axis.horizontal,
// //           children: [
// //             for (final u in p)
// //               Padding(
// //                 padding: const EdgeInsets.only(right: 8),
// //                 child: GestureDetector(
// //                   onTap: () => showDialog(
// //                     context: context,
// //                     builder: (_) => Dialog(
// //                       backgroundColor: Colors.black,
// //                       child: InteractiveViewer(child: Image.network(u)),
// //                     ),
// //                   ),
// //                   child: ClipRRect(
// //                     borderRadius: BorderRadius.circular(12),
// //                     child: Image.network(
// //                       u,
// //                       width: 150,
// //                       height: 120,
// //                       fit: BoxFit.cover,
// //                     ),
// //                   ),
// //                 ),
// //               ),
// //           ],
// //         ),
// //       ),
// //     );
// //   }

// //   Widget _noteCard(String cs) => _section(
// //     'My work note',
// //     Icons.edit_note_rounded,
// //     Column(
// //       crossAxisAlignment: CrossAxisAlignment.stretch,
// //       children: [
// //         TextField(
// //           controller: _noteCtl,
// //           enabled: cs == 'accepted',
// //           minLines: 2,
// //           maxLines: 5,
// //           decoration: const InputDecoration(
// //             hintText: 'Progress, materials used, issues on site...',
// //             border: OutlineInputBorder(),
// //           ),
// //         ),
// //         if (cs == 'accepted') ...[
// //           const SizedBox(height: 8),
// //           Align(
// //             alignment: Alignment.centerRight,
// //             child: OutlinedButton.icon(
// //               onPressed: _busy ? null : _saveNote,
// //               icon: const Icon(Icons.save_outlined, size: 18),
// //               label: const Text('Save note'),
// //             ),
// //           ),
// //         ],
// //       ],
// //     ),
// //   );

// //   // ---------- bottom action bar ----------
// //   Widget? _bar(Map<String, dynamic> d, String cs) {
// //     if (cs != 'pending' && cs != 'accepted') return null;
// //     return SafeArea(
// //       child: Container(
// //         padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
// //         decoration: const BoxDecoration(
// //           color: Colors.white,
// //           boxShadow: [BoxShadow(color: Color(0x1F000000), blurRadius: 12)],
// //         ),
// //         child: Center(
// //           heightFactor: 1,
// //           child: ConstrainedBox(
// //             constraints: const BoxConstraints(maxWidth: 760),
// //             child: cs == 'pending'
// //                 ? Row(
// //                     children: [
// //                       Expanded(
// //                         child: OutlinedButton.icon(
// //                           onPressed: _busy ? null : () => _decline(d),
// //                           style: OutlinedButton.styleFrom(
// //                             foregroundColor: _cRed,
// //                             minimumSize: const Size.fromHeight(50),
// //                           ),
// //                           icon: const Icon(Icons.close_rounded),
// //                           label: const Text('Decline'),
// //                         ),
// //                       ),
// //                       const SizedBox(width: 12),
// //                       Expanded(
// //                         flex: 2,
// //                         child: FilledButton.icon(
// //                           onPressed: _busy ? null : () => _accept(d),
// //                           style: FilledButton.styleFrom(
// //                             backgroundColor: _cOrange,
// //                             minimumSize: const Size.fromHeight(50),
// //                           ),
// //                           icon: const Icon(Icons.check_rounded),
// //                           label: const Text('Accept job'),
// //                         ),
// //                       ),
// //                     ],
// //                   )
// //                 : FilledButton.icon(
// //                     onPressed: _busy ? null : () => _complete(d),
// //                     style: FilledButton.styleFrom(
// //                       backgroundColor: _cGreen,
// //                       minimumSize: const Size.fromHeight(50),
// //                     ),
// //                     icon: const Icon(Icons.task_alt_rounded),
// //                     label: const Text('Mark work completed'),
// //                   ),
// //           ),
// //         ),
// //       ),
// //     );
// //   }
// // }
