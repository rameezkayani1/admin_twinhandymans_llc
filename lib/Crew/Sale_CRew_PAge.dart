import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// =========================================================
// CREW JOBS  (only for crew / manager / team members)
// Shows ONLY the leads assigned to the logged-in user (crewUid == uid).
//
// Open it from your crew / manager home with:
//   Get.to(() => const CrewJobsPage());
//   or Navigator.push(context, MaterialPageRoute(builder: (_) => const CrewJobsPage()));
// =========================================================

// ── Design tokens (same brand colours as login / register) ──────────────────
const _cOrange = Color(0xFFFF7A00);
const _cNavy = Color(0xFF1B1464);
const _cPeach = Color(0xFFFFE3C7);
const _cCream = Color(0xFFFFF7EE);
const _cGreen = Color(0xFF2E9E5B);
const _cRed = Color(0xFFD64545);
const _cAmber = Color(0xFFE59A00);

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

Color _stColor(String st) {
  switch (st) {
    case 'accepted':
      return _cOrange;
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
      return 'In progress';
    case 'completed':
      return 'Completed';
    case 'declined':
      return 'Declined';
    default:
      return 'New - awaiting you';
  }
}

class _Pill extends StatelessWidget {
  const _Pill(this.text, this.color);
  final String text;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: color.withOpacity(0.14),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: color.withOpacity(0.5)),
    ),
    child: Text(
      text,
      style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 12),
    ),
  );
}

// =========================================================
// JOB LIST
// =========================================================
class CrewJobsPage extends StatefulWidget {
  const CrewJobsPage({super.key});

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

  static const _tabs = {
    'pending': 'New',
    'accepted': 'Active',
    'completed': 'Completed',
    'declined': 'Declined',
  };

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _cCream,
    appBar: AppBar(
      backgroundColor: _cNavy,
      foregroundColor: Colors.white,
      title: const Text(
        'My jobs',
        style: TextStyle(fontWeight: FontWeight.w800),
      ),
    ),
    body: _uid == null
        ? const _Message(Icons.lock_outline, 'Please log in to see your jobs.')
        : FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            future: _me,
            builder: (_, me) {
              if (me.hasError) {
                return _Message(
                  Icons.error_outline,
                  'Could not check your account: ${me.error}',
                );
              }
              if (!me.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final role = _s(me.data!.data() ?? {}, 'role');
              if (!_isTeamRole(role)) {
                return const _Message(
                  Icons.block,
                  'This area is only for crew and team members.',
                );
              }
              return _list();
            },
          ),
  );

  Widget _list() => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    // Only the jobs sent to ME.
    stream: _db
        .collection('leads')
        .where('crewUid', isEqualTo: _uid)
        .snapshots(),
    builder: (_, snap) {
      if (snap.hasError) {
        return _Message(
          Icons.error_outline,
          'Could not load jobs: ${snap.error}',
        );
      }
      if (!snap.hasData) {
        return const Center(child: CircularProgressIndicator());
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

      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final e in _tabs.entries)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text('${e.value} (${count(e.key)})'),
                        selected: _tab == e.key,
                        selectedColor: _cOrange,
                        labelStyle: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: _tab == e.key ? Colors.white : _cNavy,
                        ),
                        onSelected: (_) => setState(() => _tab = e.key),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Expanded(
            child: shown.isEmpty
                ? _Message(
                    Icons.inbox_outlined,
                    'No ${_tabs[_tab]!.toLowerCase()} jobs.',
                  )
                : LayoutBuilder(
                    builder: (_, box) {
                      final wide = box.maxWidth >= 900;
                      final w = wide
                          ? (box.maxWidth - 12 * 3) / 2
                          : box.maxWidth - 24;
                      return SingleChildScrollView(
                        padding: const EdgeInsets.all(12),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 1100),
                            child: Wrap(
                              spacing: 12,
                              runSpacing: 12,
                              children: [
                                for (final d in shown)
                                  SizedBox(
                                    width: wide
                                        ? (box.maxWidth.clamp(0.0, 1100.0) -
                                                  24 -
                                                  12) /
                                              2
                                        : w,
                                    child: _JobCard(d.id, d.data()),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      );
    },
  );
}

class _JobCard extends StatelessWidget {
  const _JobCard(this.id, this.d);
  final String id;
  final Map<String, dynamic> d;

  @override
  Widget build(BuildContext context) {
    final st = _crewSt(d);
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      elevation: 1,
      shadowColor: Colors.black12,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => CrewJobDetailPage(leadId: id)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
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
                        color: _cNavy,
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
                    const Icon(
                      Icons.handyman_outlined,
                      size: 16,
                      color: _cOrange,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        _s(d, 'service'),
                        style: const TextStyle(color: Colors.black87),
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
                        style: const TextStyle(color: Colors.black54),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 10),
              Row(
                children: [
                  Text(
                    'Sent ${_fmt(_dt(d['updatedAt']) ?? _dt(d['createdAt']))}',
                    style: const TextStyle(color: Colors.black45, fontSize: 12),
                  ),
                  const Spacer(),
                  const Text(
                    'View details',
                    style: TextStyle(
                      color: _cOrange,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: _cOrange),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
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
          Icon(icon, size: 44, color: Colors.black26),
          const SizedBox(height: 10),
          Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.black54),
          ),
        ],
      ),
    ),
  );
}

// =========================================================
// JOB DETAIL  (full project + job details, accept / complete)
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
  bool _noteInit = false;
  bool _busy = false;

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
      SnackBar(content: Text(m), backgroundColor: error ? _cRed : _cGreen),
    );
  }

  Future<String?> _ask(
    String title,
    String label, {
    required bool required,
    String confirm = 'Submit',
  }) async {
    final ctl = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (d) => StatefulBuilder(
        builder: (d, set) => AlertDialog(
          title: Text(title),
          content: TextField(
            controller: ctl,
            maxLines: 3,
            autofocus: true,
            decoration: InputDecoration(labelText: label),
            onChanged: (_) => set(() {}),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(d),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: (required && ctl.text.trim().isEmpty)
                  ? null
                  : () => Navigator.pop(d, ctl.text.trim()),
              child: Text(confirm),
            ),
          ],
        ),
      ),
    );
  }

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

  Future<void> _accept(Map<String, dynamic> d) async {
    final st = _s(d, 'status');
    final who = _s(d, 'crewName').isEmpty ? 'Crew' : _s(d, 'crewName');
    await _commit(
      {
        'crewStatus': 'accepted',
        'crewAcceptedAt': FieldValue.serverTimestamp(),
        // Admin pipeline moves to "Work in progress" automatically.
        if (st == 'won' || st == 'crew_assign') 'status': 'in_progress',
      },
      'crew_accepted',
      '$who accepted the work',
      'Job accepted',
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
    final who = _s(d, 'crewName').isEmpty ? 'Crew' : _s(d, 'crewName');
    await _commit(
      {'crewStatus': 'declined', 'crewDeclineReason': why},
      'crew_declined',
      '$who declined the work. $why',
      'Job declined',
    );
  }

  Future<void> _complete(Map<String, dynamic> d) async {
    final note = await _ask(
      'Mark work completed?',
      'Completion note (what was done)',
      required: true,
      confirm: 'Complete',
    );
    if (note == null) return;
    final st = _s(d, 'status');
    final who = _s(d, 'crewName').isEmpty ? 'Crew' : _s(d, 'crewName');
    await _commit(
      {
        'crewStatus': 'completed',
        'crewCompletedAt': FieldValue.serverTimestamp(),
        'crewNote': note,
        // Admin pipeline moves to "Work completed" automatically.
        if (st == 'in_progress') 'status': 'work_completed',
      },
      'crew_completed',
      '$who completed the work. $note',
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

  @override
  Widget build(BuildContext context) =>
      StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: _ref.snapshots(),
        builder: (_, snap) {
          if (snap.hasError) {
            return Scaffold(
              appBar: AppBar(backgroundColor: _cNavy),
              body: _Message(
                Icons.error_outline,
                'Could not open this job: ${snap.error}',
              ),
            );
          }
          if (!snap.hasData) {
            return Scaffold(
              appBar: AppBar(backgroundColor: _cNavy),
              body: const Center(child: CircularProgressIndicator()),
            );
          }
          final d = snap.data!.data();
          if (d == null || _s(d, 'crewUid') != _uid) {
            return Scaffold(
              appBar: AppBar(backgroundColor: _cNavy),
              body: const _Message(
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
          return Scaffold(
            backgroundColor: _cCream,
            appBar: AppBar(
              backgroundColor: _cNavy,
              foregroundColor: Colors.white,
              title: Text(
                _customer(d),
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
            body: LayoutBuilder(
              builder: (_, box) {
                final wide = box.maxWidth >= 900;
                final cards = <Widget>[
                  _customerCard(d),
                  _jobCard(d),
                  if (_s(d, 'contractNote').isNotEmpty) _scopeCard(d),
                  if (_photos(d).isNotEmpty) _photosCard(d),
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
                          _banner(d, cs),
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
            bottomNavigationBar: _bar(d, cs),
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
  Widget _banner(Map<String, dynamic> d, String cs) {
    final c = _stColor(cs);
    final text = cs == 'pending'
        ? 'This job was sent to you. Review the details and accept or decline.'
        : cs == 'accepted'
        ? 'You accepted this job. Mark it completed when the work is done.'
        : cs == 'completed'
        ? 'Work completed on ${_fmt(_dt(d['crewCompletedAt']))}. Thank you!'
        : 'You declined this job. ${_s(d, 'crewDeclineReason')}';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.withOpacity(0.10),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.withOpacity(0.45)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: const TextStyle(color: Colors.black87, height: 1.35),
            ),
          ),
          const SizedBox(width: 10),
          _Pill(_stLabel(cs), c),
        ],
      ),
    );
  }

  Widget _section(String title, IconData icon, Widget child) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      boxShadow: const [
        BoxShadow(
          color: Color(0x14000000),
          blurRadius: 10,
          offset: Offset(0, 4),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(icon, color: _cOrange, size: 20),
            const SizedBox(width: 8),
            Text(
              title,
              style: const TextStyle(
                color: _cNavy,
                fontWeight: FontWeight.w800,
                fontSize: 15.5,
              ),
            ),
          ],
        ),
        const Divider(height: 22),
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
              style: const TextStyle(color: Colors.black45, fontSize: 13),
            ),
          ),
          Expanded(
            child: Text(
              v,
              style: const TextStyle(
                color: Colors.black87,
                fontWeight: FontWeight.w600,
              ),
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
            style: TextStyle(color: Colors.black45, fontSize: 13),
          ),
          const SizedBox(height: 4),
          Text(
            _desc(d),
            style: const TextStyle(color: Colors.black87, height: 1.4),
          ),
        ],
      ],
    ),
  );

  Widget _scopeCard(Map<String, dynamic> d) => _section(
    'Scope of work',
    Icons.assignment_outlined,
    Text(
      _s(d, 'contractNote'),
      style: const TextStyle(color: Colors.black87, height: 1.4),
    ),
  );

  Widget _photosCard(Map<String, dynamic> d) {
    final p = _photos(d);
    return _section(
      'Photos (${p.length})',
      Icons.photo_library_outlined,
      SizedBox(
        height: 120,
        child: ListView(
          scrollDirection: Axis.horizontal,
          children: [
            for (final u in p)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: GestureDetector(
                  onTap: () => showDialog(
                    context: context,
                    builder: (_) => Dialog(
                      backgroundColor: Colors.black,
                      child: InteractiveViewer(child: Image.network(u)),
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(
                      u,
                      width: 150,
                      height: 120,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ),
          ],
        ),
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
          decoration: const InputDecoration(
            hintText: 'Progress, materials used, issues on site...',
            border: OutlineInputBorder(),
          ),
        ),
        if (cs == 'accepted') ...[
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: OutlinedButton.icon(
              onPressed: _busy ? null : _saveNote,
              icon: const Icon(Icons.save_outlined, size: 18),
              label: const Text('Save note'),
            ),
          ),
        ],
      ],
    ),
  );

  // ---------- bottom action bar ----------
  Widget? _bar(Map<String, dynamic> d, String cs) {
    if (cs != 'pending' && cs != 'accepted') return null;
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        decoration: const BoxDecoration(
          color: Colors.white,
          boxShadow: [BoxShadow(color: Color(0x1F000000), blurRadius: 12)],
        ),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: cs == 'pending'
                ? Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _busy ? null : () => _decline(d),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: _cRed,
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
                          onPressed: _busy ? null : () => _accept(d),
                          style: FilledButton.styleFrom(
                            backgroundColor: _cOrange,
                            minimumSize: const Size.fromHeight(50),
                          ),
                          icon: const Icon(Icons.check_rounded),
                          label: const Text('Accept job'),
                        ),
                      ),
                    ],
                  )
                : FilledButton.icon(
                    onPressed: _busy ? null : () => _complete(d),
                    style: FilledButton.styleFrom(
                      backgroundColor: _cGreen,
                      minimumSize: const Size.fromHeight(50),
                    ),
                    icon: const Icon(Icons.task_alt_rounded),
                    label: const Text('Mark work completed'),
                  ),
          ),
        ),
      ),
    );
  }
}
