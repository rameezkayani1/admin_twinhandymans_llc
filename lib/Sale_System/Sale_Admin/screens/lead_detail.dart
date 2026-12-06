part of '../admin_sales_dashboard.dart';

// =========================================================
// STAGE DEFINITIONS (one step done -> next unlocks)
// =========================================================
class _StageDef {
  const _StageDef(this.key, this.title, this.hint, this.icon);
  final String key, title, hint;
  final IconData icon;
}

// Keep 'won' as the contract-approved key so LeadStatus.isWon keeps working.
const _stages = <_StageDef>[
  _StageDef(
    'submitted',
    'Submitted',
    'Review the lead received from the rep',
    Icons.inbox_outlined,
  ),
  _StageDef(
    'contacted',
    'Contacted',
    'Customer has been called / messaged',
    Icons.phone_in_talk_outlined,
  ),
  _StageDef(
    'estimate_scheduled',
    'Estimate scheduled',
    'Site visit / measurement booked',
    Icons.event_available_outlined,
  ),
  _StageDef(
    'estimate_sent',
    'Estimate sent',
    'Enter the estimate and the amount sent to the customer',
    Icons.send_outlined,
  ),
  _StageDef(
    'won',
    'Contract approved',
    'Record the approved contract value and details',
    Icons.handshake_outlined,
  ),
  _StageDef(
    'crew_assign',
    'Assign crew',
    'Send the job to a crew member / manager - they must accept',
    Icons.groups_outlined,
  ),
  _StageDef(
    'in_progress',
    'Work in progress',
    'Crew accepted the work - job is running on site',
    Icons.construction_outlined,
  ),
  _StageDef(
    'work_completed',
    'Work completed',
    'Job finished and handed over',
    Icons.task_alt_outlined,
  ),
  _StageDef(
    'payment_pending',
    'Payment collection',
    'Collect payment - cash or online (Stripe)',
    Icons.account_balance_wallet_outlined,
  ),
  _StageDef(
    'payment_review',
    'Payment cross-check',
    'Admin verifies every payment received',
    Icons.fact_check_outlined,
  ),
  _StageDef(
    'completed',
    'Completed',
    'Everything verified - lead closed',
    Icons.verified_outlined,
  ),
];

int _stageIndex(String status) => _stages.indexWhere((e) => e.key == status);

String _statusLabel(String status) {
  final i = _stageIndex(status);
  return i >= 0 ? _stages[i].title : LeadStatus.label(status);
}

Color _statusColor(String status) {
  final i = _stageIndex(status);
  if (i < 0) return LeadStatus.color(status);
  if (i == _stages.length - 1) return _green;
  if (i >= 4) return _cyan;
  return _accent;
}

// Extra fields stored on the lead document.
double _sentAmt(_Lead l) => double.tryParse(l.s('estimateSentAmount')) ?? 0;
String _contractNote(_Lead l) => l.s('contractNote').trim();
String _crewUid(_Lead l) => l.s('crewUid').trim();
String _crewName(_Lead l) => l.s('crewName').trim();
String _crewRole(_Lead l) => l.s('crewRole').trim();
// pending | accepted | declined  (the crew app sets accepted / declined)
String _crewStatus(_Lead l) {
  final v = l.s('crewStatus').trim();
  return v.isEmpty ? 'pending' : v;
}

// Crew accepted (or already finished) the work.
bool _crewAccepted(_Lead l) =>
    ['accepted', 'completed'].contains(_crewStatus(l));

String _userName(Map<String, dynamic> m) =>
    (m['name'] ?? m['displayName'] ?? m['fullName'] ?? m['email'] ?? 'Unnamed')
        .toString();

/// A mandatory input that must be filled before a step can be completed.
class _Req {
  const _Req(this.label, this.ok, [this.value]);
  final String label;
  final bool ok;
  final String? value;
}

/// Returns an error message if the lead may NOT move into [target], else null.
Future<String?> _gate(_Store s, _Lead l, _StageDef target) async {
  switch (target.key) {
    case 'estimate_sent':
      if (l.estimate <= 0) return 'Enter the estimate amount first.';
      if (_sentAmt(l) <= 0) return 'Enter the amount sent to the customer.';
      break;
    case 'won':
      if (l.contract <= 0) return 'Record the approved contract value first.';
      if (_contractNote(l).isEmpty) return 'Add the contract details first.';
      break;
    case 'crew_assign':
      if (_crewUid(l).isEmpty) {
        return 'Assign a crew member or manager first.';
      }
      break;
    case 'in_progress':
      if (_crewUid(l).isEmpty) {
        return 'Assign a crew member or manager first.';
      }
      if (!_crewAccepted(l)) {
        return '${_crewName(l)} has not accepted the work yet.';
      }
      break;
    case 'payment_review':
      final snap = await s.db
          .collection('leads')
          .doc(l.id)
          .collection('payments')
          .get();
      if (snap.docs.isEmpty) return 'Record at least one payment first.';
      break;
    case 'completed':
      if (l.contract <= 0 || l.paid + 0.009 < l.contract) {
        return 'Verified payments (${money(l.paid)}) must cover the full contract (${money(l.contract)}).';
      }
      break;
  }
  return null;
}

Future<void> _advanceStage(
  BuildContext c,
  _Store s,
  _Lead l,
  _StageDef target,
) async {
  final err = await _gate(s, l, target);
  if (!c.mounted) return;
  if (err != null) {
    _toast(c, err, error: true);
    return;
  }
  await _guard(
    c,
    () => s.updateLead(
      l,
      {'status': target.key},
      action: 'status',
      message: 'Stage: ${_statusLabel(l.status)} → ${target.title}',
      notifyTitle: 'Lead update: ${l.customer}',
      notifyBody: 'Now "${target.title}"',
    ),
    '${target.title} ✓',
  );
}

Future<void> _stepBack(BuildContext c, _Store s, _Lead l) async {
  final i = _stageIndex(l.status);
  if (i <= 0) return;
  final ok = await showDialog<bool>(
    context: c,
    builder: (d) => AlertDialog(
      backgroundColor: _bgMid,
      title: const Text(
        'Undo last step?',
        style: TextStyle(color: Colors.white),
      ),
      content: Text(
        'Move back from "${_stages[i].title}" to "${_stages[i - 1].title}".',
        style: const TextStyle(color: Colors.white70),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(d, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(d, true),
          child: const Text('Undo'),
        ),
      ],
    ),
  );
  if (ok != true || !c.mounted) return;
  await _guard(
    c,
    () => s.updateLead(
      l,
      {'status': _stages[i - 1].key},
      action: 'status',
      message: 'Stage reverted: ${_stages[i].title} → ${_stages[i - 1].title}',
    ),
    'Reverted',
  );
}

Future<void> _closeLead(BuildContext c, _Store s, _Lead l) async {
  final r = await _form(
    c,
    'Close lead',
    [
      const _F(
        'status',
        'Reason type',
        initial: 'lost',
        options: {
          'lost': 'Lost (customer went elsewhere)',
          'rejected': 'Rejected (not a fit)',
        },
      ),
      const _F('note', 'Reason (shown to the rep)', lines: 2),
    ],
    confirm: 'Close lead',
    color: _red,
  );
  if (r == null || !c.mounted) return;
  await _guard(
    c,
    () => s.updateLead(
      l,
      {'status': r['status']!, 'lostReason': r['note'] ?? ''},
      action: 'status',
      message: 'Closed as ${r['status']}. ${r['note'] ?? ''}',
      notifyTitle: 'Lead update: ${l.customer}',
      notifyBody: 'Closed – ${r['note'] ?? ''}',
    ),
    'Lead closed',
  );
}

// ---------------------------------------------------------
// PAYMENT SCREEN (cash / offline now, online later)
// ---------------------------------------------------------
const _offlineMethods = {
  'cash': 'Cash',
  'check': 'Check',
  'bank_transfer': 'Bank transfer (in person / wire)',
};
const _onlineMethods = {
  'card': 'Credit / debit card',
  'online_bank': 'Online bank payment',
  'payment_link': 'Payment link / wallet',
};

Future<void> _paymentScreen(
  BuildContext c,
  _Store s,
  _Lead l, {
  bool offlineOnly = false,
}) async {
  if (l.contract <= 0) {
    _toast(c, 'Record the contract value before adding payments.', error: true);
    return;
  }
  final due = math.max(0, l.contract - l.paid).toDouble();
  final amountCtl = TextEditingController(
    text: due > 0 ? due.toStringAsFixed(2) : '',
  );
  final refCtl = TextEditingController();
  var online = false;
  var method = 'cash';
  var date = DateTime.now();

  final ok = await showDialog<bool>(
    context: c,
    builder: (d) => StatefulBuilder(
      builder: (d, set) {
        final methods = online ? _onlineMethods : _offlineMethods;
        return Dialog(
          backgroundColor: _bgMid,
          insetPadding: const EdgeInsets.all(12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: BorderSide(color: Colors.white.withOpacity(0.12)),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    offlineOnly
                        ? 'Record cash / offline payment'
                        : 'Record customer payment',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Contract ${money(l.contract)} • Verified ${money(l.paid)} • Due ${money(due)}',
                    style: const TextStyle(
                      color: Colors.white54,
                      fontSize: 12.5,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (!offlineOnly) ...[
                    SegmentedButton<bool>(
                      segments: const [
                        ButtonSegment(
                          value: false,
                          icon: Icon(Icons.payments_outlined),
                          label: Text('Offline'),
                        ),
                        ButtonSegment(
                          value: true,
                          icon: Icon(Icons.language_rounded),
                          label: Text('Online'),
                        ),
                      ],
                      selected: {online},
                      onSelectionChanged: (v) => set(() {
                        online = v.first;
                        method = (online ? _onlineMethods : _offlineMethods)
                            .keys
                            .first;
                      }),
                    ),
                    const SizedBox(height: 14),
                  ],
                  DropdownButtonFormField<String>(
                    value: method,
                    isExpanded: true,
                    dropdownColor: _bgMid,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(labelText: 'Method'),
                    items: [
                      for (final e in methods.entries)
                        DropdownMenuItem(value: e.key, child: Text(e.value)),
                    ],
                    onChanged: (v) => set(() => method = v ?? method),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: amountCtl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      labelText: 'Amount received',
                      prefixText: '\$ ',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: refCtl,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: online
                          ? 'Transaction / reference ID'
                          : 'Receipt / check number (optional)',
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final p = await showDatePicker(
                        context: d,
                        initialDate: date,
                        firstDate: DateTime(2020),
                        lastDate: DateTime.now().add(const Duration(days: 1)),
                      );
                      if (p != null) set(() => date = p);
                    },
                    icon: const Icon(Icons.event_outlined, size: 18),
                    label: Text('Date received: ${fmtDate(date)}'),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'The payment is saved as unverified. It is confirmed in the "Payment cross-check" stage.',
                    style: TextStyle(color: Colors.white38, fontSize: 11.5),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: TextButton(
                          onPressed: () => Navigator.pop(d, false),
                          child: const Text('Cancel'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton(
                          onPressed: () => Navigator.pop(d, true),
                          child: const Text('Record'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );

  final amt = double.tryParse(amountCtl.text.trim()) ?? 0;
  final ref = refCtl.text.trim();
  amountCtl.dispose();
  refCtl.dispose();
  if (ok != true || !c.mounted) return;
  if (amt <= 0) {
    _toast(c, 'Enter a valid amount.', error: true);
    return;
  }
  await _guard(
    c,
    () => s.addPayment(
      l,
      amt,
      method,
      date,
      '${online ? 'Online' : 'Offline'}${ref.isEmpty ? '' : ' • $ref'}',
      false, // verified later in the cross-check stage
    ),
    'Payment recorded – awaiting cross-check',
  );
}

// =========================================================
// LEAD DETAIL  -> FULL SCREEN, RESPONSIVE, STEP BY STEP
// =========================================================
void _openLead(BuildContext c, _Store s, String id) {
  Navigator.of(c).push(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => _LeadDetail(s, id),
    ),
  );
}

class _LeadDetail extends StatefulWidget {
  const _LeadDetail(this.s, this.id);
  final _Store s;
  final String id;

  @override
  State<_LeadDetail> createState() => _LeadDetailState();
}

class _LeadDetailState extends State<_LeadDetail> {
  _Store get s => widget.s;

  int _view = 0; // step currently shown on screen
  bool _inited = false;
  int _lastCur = -99; // follows status changes made by the crew app
  final _commentCtl = TextEditingController();
  final _stepScroll = ScrollController();

  @override
  void dispose() {
    _commentCtl.dispose();
    _stepScroll.dispose();
    super.dispose();
  }

  // ---------- actions ----------
  Future<void> _assign(BuildContext c, _Lead l) async {
    final opts = {'': 'Unassigned', for (final e in s.estimators) e: e};
    final r = await _form(
      c,
      'Assign lead',
      [
        if (s.estimators.isEmpty)
          _F(
            'who',
            'Estimator / project manager name',
            initial: l.assigned,
            required: false,
          )
        else
          _F('who', 'Assign to', initial: l.assigned, options: opts),
      ],
      message: s.estimators.isEmpty
          ? 'Tip: add your team under Promos & settings to pick from a list.'
          : null,
    );
    if (r == null || !c.mounted) return;
    final who = r['who'] ?? '';
    await _guard(
      c,
      () => s.updateLead(
        l,
        {'assignedToName': who},
        action: 'assigned',
        message: who.isEmpty ? 'Unassigned' : 'Assigned to $who',
        notifyTitle: who.isEmpty ? null : 'Lead update: ${l.customer}',
        notifyBody: who.isEmpty ? null : '$who is now handling this lead.',
      ),
      'Assignment saved',
    );
  }

  /// Mandatory form for the "Estimate sent" step.
  Future<void> _estimateForm(BuildContext c, _Lead l) async {
    final r = await _form(c, 'Estimate details', [
      _F(
        'est',
        'Estimate amount (total quoted)',
        initial: l.estimate > 0 ? l.estimate.toStringAsFixed(2) : '',
        number: true,
      ),
      _F(
        'sent',
        'Amount sent to the customer',
        initial: _sentAmt(l) > 0 ? _sentAmt(l).toStringAsFixed(2) : '',
        number: true,
      ),
      _F(
        'enote',
        'Notes (optional)',
        initial: l.s('estimateNote'),
        lines: 2,
        required: false,
      ),
    ], message: 'Both amounts are required before moving to the next step.');
    if (r == null || !c.mounted) return;
    final est = double.tryParse(r['est'] ?? '') ?? 0;
    final sent = double.tryParse(r['sent'] ?? '') ?? 0;
    if (est <= 0 || sent <= 0) {
      _toast(
        c,
        'Estimate and sent amount must be greater than zero.',
        error: true,
      );
      return;
    }
    await _guard(
      c,
      () => s.updateLead(
        l,
        {
          'estimateAmount': est,
          'estimateSentAmount': sent,
          'estimateNote': r['enote'] ?? '',
        },
        action: 'financials',
        message: 'Estimate ${money(est)} • Sent ${money(sent)}',
      ),
      'Estimate saved',
    );
  }

  /// Mandatory form for the "Contract approved" step.
  Future<void> _contractForm(BuildContext c, _Lead l) async {
    final r = await _form(c, 'Approved contract', [
      _F(
        'cv',
        'Approved contract value',
        initial: l.contract > 0 ? l.contract.toStringAsFixed(2) : '',
        number: true,
      ),
      _F(
        'cnote',
        'Contract details / scope of work',
        initial: _contractNote(l),
        lines: 3,
      ),
    ], message: 'Commission is calculated from the approved contract value.');
    if (r == null || !c.mounted) return;
    final cv = double.tryParse(r['cv'] ?? '') ?? 0;
    if (cv <= 0) {
      _toast(c, 'Contract value must be greater than zero.', error: true);
      return;
    }
    await _guard(
      c,
      () => s.updateLead(
        l,
        {'contractValue': cv, 'contractNote': r['cnote'] ?? ''},
        action: 'financials',
        message: 'Contract value ${money(cv)}. ${r['cnote'] ?? ''}',
        notifyTitle: cv != l.contract
            ? 'Contract approved: ${l.customer}'
            : null,
        notifyBody: cv != l.contract
            ? 'Contract value ${money(cv, cents: false)}. Commission is tracked in your Commissions tab.'
            : null,
      ),
      'Contract saved',
    );
  }

  Future<void> _financials(BuildContext c, _Lead l) async {
    final r = await _form(c, 'Estimate & contract', [
      _F(
        'est',
        'Estimate amount',
        initial: l.estimate > 0 ? l.estimate.toStringAsFixed(2) : '',
        number: true,
        required: false,
      ),
      _F(
        'cv',
        'Approved contract value',
        initial: l.contract > 0 ? l.contract.toStringAsFixed(2) : '',
        number: true,
        required: false,
      ),
    ], message: 'Commission is calculated from the approved contract value.');
    if (r == null || !c.mounted) return;
    final est = double.tryParse(r['est'] ?? '') ?? 0;
    final cv = double.tryParse(r['cv'] ?? '') ?? 0;
    await _guard(
      c,
      () => s.updateLead(
        l,
        {'estimateAmount': est, 'contractValue': cv},
        action: 'financials',
        message: 'Estimate ${money(est)} • Contract value ${money(cv)}',
        notifyTitle: cv != l.contract && cv > 0
            ? 'Contract approved: ${l.customer}'
            : null,
        notifyBody: cv > 0
            ? 'Contract value ${money(cv, cents: false)}. Commission is tracked in your Commissions tab.'
            : null,
      ),
      'Saved',
    );
  }

  // ---------- crew / manager assignment ----------
  // Roles that can receive work (matched case-insensitively, so
  // 'Crew', 'CREW' or 'crew member' all work).
  static bool _isTeamRole(String r) {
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

  static String _roleKey(String r) {
    final x = r.toLowerCase().trim();
    if (x.contains('crew')) return 'crew';
    if (x.contains('manager')) return 'manager';
    return 'user';
  }

  Future<Map<String, String>?> _pickCrew(BuildContext c) {
    // Load users once; filter on the device so role spelling / case in
    // Firestore does not matter.
    final fut = s.db.collection('users').limit(500).get();
    var filter = 'all';
    var query = '';
    return showDialog<Map<String, String>>(
      context: c,
      builder: (d) => StatefulBuilder(
        builder: (d, set) => Dialog(
          backgroundColor: _bgMid,
          insetPadding: const EdgeInsets.all(12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: BorderSide(color: Colors.white.withOpacity(0.12)),
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 520,
              maxHeight: MediaQuery.of(d).size.height * 0.85,
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Assign work to',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      labelText: 'Search name or email',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: (v) => set(() => query = v.trim().toLowerCase()),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      for (final r in ['all', 'crew', 'manager', 'user'])
                        ChoiceChip(
                          label: Text(
                            r == 'all'
                                ? 'All'
                                : r[0].toUpperCase() + r.substring(1),
                          ),
                          selected: filter == r,
                          onSelected: (_) => set(() => filter = r),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Flexible(
                    child: FutureBuilder<QuerySnapshot<Map<String, dynamic>>>(
                      future: fut,
                      builder: (_, snap) {
                        if (snap.hasError) {
                          return Padding(
                            padding: const EdgeInsets.all(12),
                            child: Text(
                              'Could not load team: ${snap.error}',
                              style: const TextStyle(color: Colors.white70),
                            ),
                          );
                        }
                        if (!snap.hasData) {
                          return const Padding(
                            padding: EdgeInsets.all(24),
                            child: Center(child: CircularProgressIndicator()),
                          );
                        }
                        final all = snap.data!.docs;
                        final team = all
                            .where(
                              (e) => _isTeamRole(
                                (e.data()['role'] ?? '').toString(),
                              ),
                            )
                            .toList();
                        final docs = team.where((e) {
                          final m = e.data();
                          final rk = _roleKey((m['role'] ?? '').toString());
                          if (filter != 'all' && rk != filter) return false;
                          if (query.isEmpty) return true;
                          return _userName(m).toLowerCase().contains(query) ||
                              (m['email'] ?? '')
                                  .toString()
                                  .toLowerCase()
                                  .contains(query);
                        }).toList();
                        if (docs.isEmpty) {
                          final counts = <String, int>{};
                          for (final e in all) {
                            final r = (e.data()['role'] ?? '').toString();
                            final k = r.isEmpty ? '(no role)' : r;
                            counts[k] = (counts[k] ?? 0) + 1;
                          }
                          final summary = counts.entries
                              .map((e) => '${e.key} (${e.value})')
                              .join(', ');
                          return Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'No team members found.',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Users loaded: ${all.length}. Roles found: ${summary.isEmpty ? 'none' : summary}.',
                                  style: const TextStyle(
                                    color: Colors.white54,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                const Text(
                                  'Set a user role to crew, manager or user in Firestore (users > role) to list them here.',
                                  style: TextStyle(
                                    color: Colors.white38,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }
                        return ListView(
                          shrinkWrap: true,
                          children: [
                            for (final u in docs)
                              ListTile(
                                leading: const CircleAvatar(
                                  child: Icon(Icons.person_outline),
                                ),
                                title: Text(
                                  _userName(u.data()),
                                  style: const TextStyle(color: Colors.white),
                                ),
                                subtitle: Text(
                                  '${(u.data()['role'] ?? '').toString()}'
                                  '${(u.data()['email'] ?? '').toString().isEmpty ? '' : ' • ${u.data()['email']}'}',
                                  style: const TextStyle(color: Colors.white54),
                                ),
                                onTap: () => Navigator.pop(d, {
                                  'uid': u.id,
                                  'name': _userName(u.data()),
                                  'role': (u.data()['role'] ?? '')
                                      .toString()
                                      .toLowerCase()
                                      .trim(),
                                }),
                              ),
                          ],
                        );
                      },
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(d),
                    child: const Text('Cancel'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _assignCrew(BuildContext c, _Lead l) async {
    final p = await _pickCrew(c);
    if (p == null || !c.mounted) return;
    await _guard(
      c,
      () => s.updateLead(
        l,
        {
          'crewUid': p['uid']!,
          'crewName': p['name']!,
          'crewRole': p['role']!,
          'crewStatus': 'pending',
        },
        action: 'assigned',
        message:
            'Work assigned to ${p['name']} (${p['role']}) - awaiting acceptance',
      ),
      'Work sent to ${p['name']}',
    );
  }

  Future<void> _acceptOverride(BuildContext c, _Lead l) async {
    final ok = await showDialog<bool>(
      context: c,
      builder: (d) => AlertDialog(
        backgroundColor: _bgMid,
        title: const Text(
          'Mark as accepted?',
          style: TextStyle(color: Colors.white),
        ),
        content: Text(
          'Confirm that ${_crewName(l)} has accepted this work. Normally they accept it themselves in their app.',
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(d, true),
            child: const Text('Mark accepted'),
          ),
        ],
      ),
    );
    if (ok != true || !c.mounted) return;
    await _guard(
      c,
      () => s.updateLead(
        l,
        {'crewStatus': 'accepted'},
        action: 'assigned',
        message: '${_crewName(l)} accepted the work (confirmed by admin)',
      ),
      'Marked as accepted',
    );
  }

  Future<void> _sendComment(_Lead l, _StageDef st) async {
    final t = _commentCtl.text.trim();
    if (t.isEmpty) return;
    _commentCtl.clear();
    FocusScope.of(context).unfocus();
    await _guard(
      context,
      () => s.addNote(l, '[${st.title}] $t'),
      'Comment added',
    );
  }

  Future<void> _continueFrom(_Lead l, _StageDef st, int idx) async {
    await _advanceStage(context, s, l, st);
    if (!mounted) return;
    final now = s.lead(widget.id);
    if (now != null && _stageIndex(now.status) >= idx) {
      _goTo(math.min(idx + 1, _stages.length - 1));
    }
  }

  void _goTo(int i) {
    setState(() => _view = i);
    if (_stepScroll.hasClients) {
      _stepScroll.animateTo(
        math.max(0.0, i * 96.0 - 120),
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  // ---------- mandatory requirements per step ----------
  List<_Req> _reqs(_Lead l, _StageDef st) {
    switch (st.key) {
      case 'estimate_sent':
        return [
          _Req(
            'Estimate amount',
            l.estimate > 0,
            l.estimate > 0 ? money(l.estimate) : null,
          ),
          _Req(
            'Amount sent to customer',
            _sentAmt(l) > 0,
            _sentAmt(l) > 0 ? money(_sentAmt(l)) : null,
          ),
        ];
      case 'won':
        return [
          _Req(
            'Approved contract value',
            l.contract > 0,
            l.contract > 0 ? money(l.contract) : null,
          ),
          _Req(
            'Contract details / scope',
            _contractNote(l).isNotEmpty,
            _contractNote(l).isEmpty ? null : 'Added',
          ),
        ];
      case 'crew_assign':
        return [
          _Req(
            'Crew member / manager assigned',
            _crewUid(l).isNotEmpty,
            _crewUid(l).isEmpty ? null : '${_crewName(l)} (${_crewRole(l)})',
          ),
        ];
      case 'in_progress':
        return [
          _Req(
            _crewUid(l).isEmpty
                ? 'Work accepted by crew'
                : 'Work accepted by ${_crewName(l)}',
            _crewUid(l).isNotEmpty && _crewAccepted(l),
            _crewUid(l).isEmpty ? 'Not assigned' : _crewStatus(l),
          ),
        ];
    }
    return const [];
  }

  Future<void> _fill(_Lead l, _StageDef st) async {
    switch (st.key) {
      case 'estimate_sent':
        return _estimateForm(context, l);
      case 'won':
        return _contractForm(context, l);
      case 'crew_assign':
        return _assignCrew(context, l);
      case 'in_progress':
        if (_crewUid(l).isEmpty) return _assignCrew(context, l);
        return _acceptOverride(context, l);
    }
  }

  // ---------- build ----------
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: s,
    builder: (context, _) {
      final l = s.lead(widget.id);
      if (l == null) {
        return Scaffold(
          backgroundColor: _bgMid,
          appBar: AppBar(backgroundColor: Colors.transparent),
          body: const _Empty(Icons.search_off, 'Lead not found.'),
        );
      }
      final cur = _stageIndex(l.status);
      final closed = cur < 0;
      if (!_inited) {
        _inited = true;
        _view = closed ? 0 : cur;
      } else if (cur != _lastCur && cur >= 0) {
        // Status changed (e.g. crew accepted / completed the work):
        // jump to the current step automatically.
        _view = cur;
      }
      _lastCur = cur;
      final last = _stages.length - 1;
      final maxView = closed ? last : math.min(cur + 1, last);
      if (_view > maxView) _view = maxView;
      final st = _stages[_view];
      final reqs = _reqs(l, st);

      return Scaffold(
        backgroundColor: _bgMid,
        appBar: AppBar(
          backgroundColor: _bgMid,
          elevation: 0,
          titleSpacing: 0,
          leading: IconButton(
            icon: const Icon(Icons.close, color: Colors.white70),
            onPressed: () => Navigator.of(context).pop(),
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l.customer,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                _statusLabel(l.status),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: _statusColor(l.status),
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          actions: [
            if (!closed)
              PopupMenuButton<String>(
                color: _bgMid,
                iconColor: Colors.white70,
                onSelected: (v) {
                  if (v == 'undo') _stepBack(context, s, l);
                  if (v == 'close') _closeLead(context, s, l);
                },
                itemBuilder: (_) => [
                  if (cur > 0)
                    const PopupMenuItem(
                      value: 'undo',
                      child: Text(
                        'Undo last step',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  const PopupMenuItem(
                    value: 'close',
                    child: Text(
                      'Close as lost / rejected',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ],
              ),
          ],
        ),
        body: Column(
          children: [
            _stepper(l, cur, closed, maxView),
            const Divider(color: Colors.white12, height: 1),
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) {
                  final w = box.maxWidth;
                  final wide = w >= 980;
                  final pad = w < 600 ? 12.0 : 16.0;
                  return Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: wide ? 1100 : 860),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        child: SingleChildScrollView(
                          key: ValueKey('step-$_view'),
                          padding: EdgeInsets.all(pad),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _stepBanner(l, st, _view, cur, closed),
                              if (reqs.isNotEmpty) ...[
                                const SizedBox(height: 12),
                                _reqCard(l, st, reqs, closed),
                              ],
                              const SizedBox(height: 12),
                              _layoutCards(_stepBody(l, st), wide),
                              const SizedBox(height: 12),
                              _comments(l, st),
                              const SizedBox(height: 24),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            _bottomBar(l, st, cur, closed, reqs),
          ],
        ),
      );
    },
  );

  // ---------- responsive card layout ----------
  Widget _layoutCards(List<Widget> items, bool wide) {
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
    final left = <Widget>[], right = <Widget>[];
    for (var i = 0; i < items.length; i++) {
      (i.isEven ? left : right).add(items[i]);
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: col(left)),
        const SizedBox(width: 12),
        Expanded(child: col(right)),
      ],
    );
  }

  // ---------- top stepper ----------
  Widget _stepper(_Lead l, int cur, bool closed, int maxView) {
    final done = closed ? 0.0 : (cur + 1) / _stages.length;
    return Container(
      color: Colors.black.withOpacity(0.15),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: done,
                    minHeight: 6,
                    backgroundColor: Colors.white12,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      closed ? _red : _green,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                closed ? 'Closed' : '${(done * 100).round()}%',
                style: const TextStyle(
                  color: Colors.white70,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (_, b) {
              final fits = b.maxWidth >= _stages.length * 96;
              if (fits) {
                // Wide screens: spread all steps evenly, no scrolling.
                return Row(
                  children: [
                    for (var i = 0; i < _stages.length; i++)
                      Expanded(child: _stepChip(i, cur, closed, maxView)),
                  ],
                );
              }
              return SingleChildScrollView(
                controller: _stepScroll,
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (var i = 0; i < _stages.length; i++)
                      _stepChip(i, cur, closed, maxView, width: 88),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _stepChip(int i, int cur, bool closed, int maxView, {double? width}) {
    final st = _stages[i];
    final isDone = !closed && i <= cur;
    final isNext = !closed && i == cur + 1;
    final selected = i == _view;
    final locked = i > maxView;
    final color = isDone ? _green : (isNext ? _accent : Colors.white24);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: locked
          ? () => _toast(
              context,
              'Complete the previous step first.',
              error: true,
            )
          : () => _goTo(i),
      child: SizedBox(
        width: width,
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Container(
                    height: 2,
                    color: i == 0
                        ? Colors.transparent
                        : (i <= cur && !closed ? _green : Colors.white12),
                  ),
                ),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: selected ? 36 : 30,
                  height: selected ? 36 : 30,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isDone
                        ? _green
                        : (isNext ? _accent.withOpacity(0.2) : Colors.white10),
                    border: Border.all(
                      color: selected ? Colors.white : color,
                      width: selected ? 2.5 : 2,
                    ),
                  ),
                  child: Icon(
                    isDone
                        ? Icons.check_rounded
                        : (locked ? Icons.lock_outline_rounded : st.icon),
                    size: 16,
                    color: isDone ? Colors.black87 : color,
                  ),
                ),
                Expanded(
                  child: Container(
                    height: 2,
                    color: i == _stages.length - 1
                        ? Colors.transparent
                        : (i < cur && !closed ? _green : Colors.white12),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              st.title,
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                height: 1.2,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                color: selected
                    ? Colors.white
                    : (locked ? Colors.white30 : Colors.white70),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------- step banner ----------
  Widget _stepBanner(_Lead l, _StageDef st, int i, int cur, bool closed) {
    final isDone = !closed && i <= cur;
    final color = closed ? _red : (isDone ? _green : _accent);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withOpacity(0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(st.icon, color: color, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'STEP ${i + 1} OF ${_stages.length}',
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 11,
                        letterSpacing: 1.2,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      st.title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      st.hint,
                      style: const TextStyle(
                        color: Colors.white60,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              if (isDone) ...[const SizedBox(width: 8), _Pill('Done', _green)],
            ],
          ),
          if (closed) ...[
            const SizedBox(height: 10),
            Text(
              'This lead is ${_statusLabel(l.status)}. ${l.s('lostReason')}',
              style: const TextStyle(color: Colors.white70),
            ),
          ],
        ],
      ),
    );
  }

  // ---------- mandatory inputs card ----------
  Widget _reqCard(_Lead l, _StageDef st, List<_Req> reqs, bool closed) {
    final allOk = reqs.every((r) => r.ok);
    final color = allOk ? _green : _amber;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                allOk ? Icons.check_circle_outline : Icons.error_outline,
                color: color,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  allOk
                      ? 'Required details complete'
                      : 'Required before you can continue',
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
              ),
              if (!closed)
                TextButton.icon(
                  onPressed: () => _fill(l, st),
                  icon: Icon(
                    allOk ? Icons.edit_outlined : Icons.edit_note,
                    size: 16,
                  ),
                  label: Text(allOk ? 'Edit' : 'Fill now'),
                ),
            ],
          ),
          const SizedBox(height: 6),
          for (final r in reqs)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  Icon(
                    r.ok
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked,
                    size: 18,
                    color: r.ok ? _green : Colors.white38,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      r.label,
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ),
                  if (r.value != null)
                    Flexible(
                      child: Text(
                        r.value!,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  // ---------- step bodies ----------
  List<Widget> _stepBody(_Lead l, _StageDef st) {
    switch (st.key) {
      case 'submitted':
        return [
          _customerCard(l),
          _jobCard(l),
          if (l.photos.isNotEmpty) _photosCard(l),
          _assignCard(l),
        ];
      case 'contacted':
        return [_customerCard(l), _assignCard(l)];
      case 'estimate_scheduled':
        return [_assignCard(l), _customerCard(l), _jobCard(l)];
      case 'estimate_sent':
        return [_financialCard(l), _jobCard(l)];
      case 'won':
        return [_financialCard(l), _commissionCard(l)];
      case 'crew_assign':
        return [_crewCard(l), _jobCard(l), _customerCard(l)];
      case 'in_progress':
        return [_crewCard(l), _jobCard(l)];
      case 'work_completed':
        return [_jobCard(l), if (l.photos.isNotEmpty) _photosCard(l)];
      case 'payment_pending':
        return [_financialCard(l), _payChooser(l), _paymentsCard(l)];
      case 'payment_review':
        return [_financialCard(l), _paymentsCard(l)];
      case 'completed':
      default:
        return [
          _financialCard(l),
          _paymentsCard(l),
          _commissionCard(l),
          _historyCard(l),
        ];
    }
  }

  Widget _crewCard(_Lead l) {
    final has = _crewUid(l).isNotEmpty;
    final cs = _crewStatus(l);
    final color = (cs == 'accepted' || cs == 'completed')
        ? _green
        : (cs == 'declined' ? _red : _amber);
    final label = cs == 'completed'
        ? 'Work completed by crew'
        : cs == 'accepted'
        ? 'Accepted - work in progress'
        : (cs == 'declined' ? 'Declined' : 'Awaiting acceptance');
    return _Card(
      title: 'Crew / manager assignment',
      icon: Icons.groups_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!has)
            const Text(
              'No one assigned yet. Pick a crew member, manager or user. The job is sent to them and they must accept it.',
              style: TextStyle(color: Colors.white54, height: 1.4),
            )
          else ...[
            _KV('Assigned to', _crewName(l)),
            _KV('Role', _crewRole(l).isEmpty ? '—' : _crewRole(l)),
            Align(alignment: Alignment.centerLeft, child: _Pill(label, color)),
            if (cs == 'declined' && l.s('crewDeclineReason').isNotEmpty)
              _KV(
                'Decline reason',
                l.s('crewDeclineReason'),
                color: const Color(0xFFFFB4B4),
              ),
            if (l.s('crewNote').isNotEmpty) _KV('Crew note', l.s('crewNote')),
          ],
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _Btn(
                has ? 'Reassign' : 'Assign work',
                Icons.group_add_outlined,
                _cyan,
                () => _assignCrew(context, l),
                filled: !has,
              ),
              if (has && cs != 'accepted' && cs != 'completed')
                _Btn(
                  'Mark accepted (admin)',
                  Icons.how_to_reg_outlined,
                  _green,
                  () => _acceptOverride(context, l),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _customerCard(_Lead l) => _Card(
    title: 'Customer',
    icon: Icons.person_outline,
    child: Column(
      children: [
        _KV('Phone', l.phone, onCopy: true),
        _KV('Email', l.email.isEmpty ? '—' : l.email, onCopy: true),
        _KV('Address', l.address, onCopy: true),
        const Padding(
          padding: EdgeInsets.only(top: 4),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Long-press a value to copy',
              style: TextStyle(color: Colors.white30, fontSize: 11),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _jobCard(_Lead l) => _Card(
    title: 'Job details',
    icon: Icons.handyman_outlined,
    child: Column(
      children: [
        _KV('Service', l.service),
        _KV('Customer budget', l.budget),
        _KV('Submitted', fmtDate(l.created)),
        _KV(
          'Rep',
          '${s.repLabel(l.repUid, l.repName)}${l.repId.isEmpty ? '' : '  (${l.repId})'}',
        ),
        if (l.desc.isNotEmpty) ...[
          const Divider(color: Colors.white12),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              l.desc,
              style: const TextStyle(color: Colors.white70, height: 1.4),
            ),
          ),
        ],
        if (l.s('lostReason').isNotEmpty)
          _KV(
            'Closed reason',
            l.s('lostReason'),
            color: const Color(0xFFFFB4B4),
          ),
      ],
    ),
  );

  Widget _photosCard(_Lead l) => _Card(
    title: 'Photos (${l.photos.length})',
    icon: Icons.photo_library_outlined,
    child: SizedBox(
      height: 120,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          for (final u in l.photos)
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

  Widget _assignCard(_Lead l) => _Card(
    title: 'Assignment',
    icon: Icons.person_add_alt_1_outlined,
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      runSpacing: 8,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 180, maxWidth: 420),
          child: _KV(
            'Assigned to',
            l.assigned.isEmpty ? 'Unassigned' : l.assigned,
            color: l.assigned.isEmpty ? _amber : null,
          ),
        ),
        _Btn(
          'Assign',
          Icons.person_add_alt_1_outlined,
          _cyan,
          () => _assign(context, l),
        ),
      ],
    ),
  );

  Widget _financialCard(_Lead l) => _Card(
    title: 'Estimate & contract',
    icon: Icons.request_quote_outlined,
    trailing: TextButton(
      onPressed: () => _financials(context, l),
      child: const Text('Edit'),
    ),
    child: Column(
      children: [
        _KV('Estimate', l.estimate > 0 ? money(l.estimate) : '—'),
        _KV('Sent to customer', _sentAmt(l) > 0 ? money(_sentAmt(l)) : '—'),
        _KV(
          'Contract value',
          l.contract > 0 ? money(l.contract) : 'Not set',
          color: l.contract > 0 ? _cyan : _amber,
        ),
        if (_contractNote(l).isNotEmpty)
          _KV('Contract details', _contractNote(l)),
        _KV('Verified paid', money(l.paid)),
        _KV(
          'Balance due',
          l.contract > 0 ? money(math.max(0, l.contract - l.paid)) : '—',
        ),
      ],
    ),
  );

  // ---------- payment method chooser: Cash or Online (Stripe) ----------
  Widget _payChooser(_Lead l) => _Card(
    title: 'How is the customer paying?',
    icon: Icons.payments_outlined,
    child: LayoutBuilder(
      builder: (_, b) {
        final cash = _payOption(
          'Pay in cash / offline',
          'Cash, check or bank transfer received in person',
          Icons.payments_outlined,
          _green,
          () => _paymentScreen(context, s, l, offlineOnly: true),
        );
        final online = _payOption(
          'Pay online (Stripe)',
          'Card / online checkout - integration coming soon',
          Icons.credit_card_rounded,
          _cyan,
          () => showDialog(
            context: context,
            builder: (d) => AlertDialog(
              backgroundColor: _bgMid,
              title: const Text(
                'Stripe payments',
                style: TextStyle(color: Colors.white),
              ),
              content: const Text(
                'Online payment via Stripe will be connected in the next update. For now, please record the payment as cash / offline.',
                style: TextStyle(color: Colors.white70),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(d),
                  child: const Text('OK'),
                ),
              ],
            ),
          ),
          badge: 'Soon',
        );
        if (b.maxWidth >= 520) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: cash),
              const SizedBox(width: 12),
              Expanded(child: online),
            ],
          );
        }
        return Column(children: [cash, const SizedBox(height: 12), online]);
      },
    ),
  );

  Widget _payOption(
    String title,
    String sub,
    IconData icon,
    Color color,
    VoidCallback onTap, {
    String? badge,
  }) => InkWell(
    borderRadius: BorderRadius.circular(16),
    onTap: onTap,
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.45)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 14.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  sub,
                  style: const TextStyle(color: Colors.white60, fontSize: 12),
                ),
              ],
            ),
          ),
          if (badge != null) ...[
            const SizedBox(width: 8),
            _Pill(badge, color),
          ] else
            Icon(Icons.chevron_right_rounded, color: color),
        ],
      ),
    ),
  );

  Widget _paymentsCard(_Lead l) => _Card(
    title: 'Customer payments',
    icon: Icons.account_balance_outlined,
    child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: s.db
          .collection('leads')
          .doc(l.id)
          .collection('payments')
          .orderBy('date', descending: true)
          .snapshots(),
      builder: (_, snap) {
        final docs = snap.data?.docs ?? [];
        if (docs.isEmpty) {
          return const Text(
            'No payments recorded.',
            style: TextStyle(color: Colors.white38),
          );
        }
        return Column(
          children: [
            for (final p in docs)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(
                  money(_num(p.data()['amount'])),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  '${_ts(p.data()['date']) == null ? '' : fmtDate(_ts(p.data()['date'])!)} • ${_payMethods[p.data()['method']] ?? _offlineMethods[p.data()['method']] ?? _onlineMethods[p.data()['method']] ?? p.data()['method'] ?? ''}'
                  '${(p.data()['note'] ?? '').toString().isEmpty ? '' : ' • ${p.data()['note']}'}',
                  style: const TextStyle(color: Colors.white54, fontSize: 12),
                ),
                trailing: p.data()['verified'] == true
                    ? TextButton(
                        onPressed: () => _guard(
                          context,
                          () => s.setPaymentVerified(
                            l,
                            p.id,
                            _num(p.data()['amount']),
                            false,
                          ),
                          'Updated',
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.verified, color: _green, size: 16),
                            SizedBox(width: 4),
                            Text('Verified', style: TextStyle(color: _green)),
                          ],
                        ),
                      )
                    : FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: _amber,
                          foregroundColor: Colors.black87,
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: () => _guard(
                          context,
                          () => s.setPaymentVerified(
                            l,
                            p.id,
                            _num(p.data()['amount']),
                            true,
                          ),
                          'Payment verified',
                        ),
                        child: const Text('Verify'),
                      ),
              ),
          ],
        );
      },
    ),
  );

  Widget _commissionCard(_Lead l) {
    final cm = s.comOf(l.id);
    return _Card(
      title: 'Rep commission',
      icon: Icons.percent_rounded,
      trailing: cm == null
          ? null
          : TextButton(
              onPressed: () => _comHistoryDialog(context, cm.id),
              child: const Text('History'),
            ),
      child: cm == null
          ? Text(
              'Created automatically when the lead is won with a contract value. Rate: ${_pct(s.repRate(l.repUid))}.',
              style: const TextStyle(color: Colors.white54, height: 1.4),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Pill(_comLabel(cm.status), _comColor(cm.status)),
                const SizedBox(height: 8),
                _KV('Rate', _pct(cm.rate)),
                _KV('Total commission', money(cm.total)),
                _KV('Released (verified)', money(cm.rel)),
                _KV('Paid out', money(cm.paid)),
                if (cm.paidAt != null)
                  _KV('Last paid', '${fmtDate(cm.paidAt!)} • ${cm.method}'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (cm.underReview > 0)
                      _Btn(
                        'Approve',
                        Icons.check_rounded,
                        _green,
                        () => _approveCom(context, s, cm),
                        filled: true,
                      ),
                    if (cm.ready > 0)
                      _Btn(
                        'Mark paid',
                        Icons.payments_outlined,
                        _cyan,
                        () => _payCom(context, s, cm),
                        filled: true,
                      ),
                    _Btn(
                      'Adjust rate',
                      Icons.tune_rounded,
                      _accent,
                      () => _rateCom(context, s, cm),
                    ),
                    _Btn(
                      cm.status == 'void' ? 'Restore' : 'Void',
                      Icons.block,
                      _red,
                      () => _voidCom(context, s, cm),
                    ),
                  ],
                ),
              ],
            ),
    );
  }

  Widget _historyCard(_Lead l) => _Card(
    title: 'Full activity history',
    icon: Icons.history_rounded,
    child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: s.db
          .collection('leads')
          .doc(l.id)
          .collection('history')
          .orderBy('at', descending: true)
          .snapshots(),
      builder: (_, snap) {
        final docs = snap.data?.docs ?? [];
        if (docs.isEmpty) {
          return const Text(
            'No activity yet.',
            style: TextStyle(color: Colors.white38),
          );
        }
        return Column(children: [for (final d in docs) _HistoryTile(d.data())]);
      },
    ),
  );

  // ---------- per-step comments ----------
  Widget _comments(_Lead l, _StageDef st) {
    final prefix = '[${st.title}]';
    return _Card(
      title: 'Comments & review – ${st.title}',
      icon: Icons.rate_review_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: TextField(
                  controller: _commentCtl,
                  minLines: 1,
                  maxLines: 4,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Add a comment / thought for this step',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                onPressed: () => _sendComment(l, st),
                icon: const Icon(Icons.send_rounded, size: 18),
              ),
            ],
          ),
          const SizedBox(height: 10),
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: s.db
                .collection('leads')
                .doc(l.id)
                .collection('history')
                .orderBy('at', descending: true)
                .snapshots(),
            builder: (_, snap) {
              final docs = (snap.data?.docs ?? [])
                  .where(
                    (d) => d.data().values.any(
                      (v) => v.toString().startsWith(prefix),
                    ),
                  )
                  .toList();
              if (docs.isEmpty) {
                return const Text(
                  'No comments on this step yet.',
                  style: TextStyle(color: Colors.white38, fontSize: 12.5),
                );
              }
              return Column(
                children: [for (final d in docs) _HistoryTile(d.data())],
              );
            },
          ),
        ],
      ),
    );
  }

  // ---------- bottom navigation ----------
  Widget _bottomBar(
    _Lead l,
    _StageDef st,
    int cur,
    bool closed,
    List<_Req> reqs,
  ) {
    final last = _stages.length - 1;
    final isPending = !closed && _view == cur + 1;
    final reqOk = reqs.every((r) => r.ok);
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.25),
          border: const Border(top: BorderSide(color: Colors.white12)),
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 860),
            child: LayoutBuilder(
              builder: (_, b) {
                final narrow = b.maxWidth < 520;
                Widget? primary;
                if (isPending && !reqOk) {
                  primary = FilledButton.icon(
                    onPressed: () => _fill(l, st),
                    icon: const Icon(Icons.edit_note, size: 18),
                    label: const Text('Fill required details'),
                  );
                } else if (isPending) {
                  primary = FilledButton.icon(
                    onPressed: () => _continueFrom(l, st, _view),
                    icon: const Icon(Icons.lock_open_rounded, size: 18),
                    label: Text(
                      narrow
                          ? 'Mark done & continue'
                          : 'Mark "${st.title}" & continue',
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                } else if (_view < last && (closed || _view + 1 <= cur + 1)) {
                  primary = FilledButton.icon(
                    onPressed: () => _goTo(_view + 1),
                    icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                    label: const Text('Next'),
                  );
                }
                final back = _view > 0
                    ? OutlinedButton.icon(
                        onPressed: () => _goTo(_view - 1),
                        icon: const Icon(Icons.arrow_back_rounded, size: 18),
                        label: const Text('Back'),
                      )
                    : null;
                return Row(
                  children: [
                    if (back != null) back,
                    if (back != null && primary != null && narrow)
                      const SizedBox(width: 10),
                    if (narrow && primary != null)
                      Expanded(child: primary)
                    else ...[
                      const Spacer(),
                      if (primary != null) primary,
                    ],
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
// part of '../admin_sales_dashboard.dart';

// // =========================================================
// // STAGE DEFINITIONS (one step done -> next unlocks)
// // =========================================================
// class _StageDef {
//   const _StageDef(this.key, this.title, this.hint, this.icon);
//   final String key, title, hint;
//   final IconData icon;
// }

// // Keep 'won' as the contract-approved key so LeadStatus.isWon keeps working.
// const _stages = <_StageDef>[
//   _StageDef(
//     'submitted',
//     'Submitted',
//     'Review the lead received from the rep',
//     Icons.inbox_outlined,
//   ),
//   _StageDef(
//     'contacted',
//     'Contacted',
//     'Customer has been called / messaged',
//     Icons.phone_in_talk_outlined,
//   ),
//   _StageDef(
//     'estimate_scheduled',
//     'Estimate scheduled',
//     'Site visit / measurement booked',
//     Icons.event_available_outlined,
//   ),
//   _StageDef(
//     'estimate_sent',
//     'Estimate sent',
//     'Enter the estimate and the amount sent to the customer',
//     Icons.send_outlined,
//   ),
//   _StageDef(
//     'won',
//     'Contract approved',
//     'Record the approved contract value and details',
//     Icons.handshake_outlined,
//   ),
//   _StageDef(
//     'crew_assign',
//     'Assign crew',
//     'Send the job to a crew member / manager - they must accept',
//     Icons.groups_outlined,
//   ),
//   _StageDef(
//     'in_progress',
//     'Work in progress',
//     'Crew accepted the work - job is running on site',
//     Icons.construction_outlined,
//   ),
//   _StageDef(
//     'work_completed',
//     'Work completed',
//     'Job finished and handed over',
//     Icons.task_alt_outlined,
//   ),
//   _StageDef(
//     'payment_pending',
//     'Payment collection',
//     'Collect payment - cash or online (Stripe)',
//     Icons.account_balance_wallet_outlined,
//   ),
//   _StageDef(
//     'payment_review',
//     'Payment cross-check',
//     'Admin verifies every payment received',
//     Icons.fact_check_outlined,
//   ),
//   _StageDef(
//     'completed',
//     'Completed',
//     'Everything verified - lead closed',
//     Icons.verified_outlined,
//   ),
// ];

// int _stageIndex(String status) => _stages.indexWhere((e) => e.key == status);

// String _statusLabel(String status) {
//   final i = _stageIndex(status);
//   return i >= 0 ? _stages[i].title : LeadStatus.label(status);
// }

// Color _statusColor(String status) {
//   final i = _stageIndex(status);
//   if (i < 0) return LeadStatus.color(status);
//   if (i == _stages.length - 1) return _green;
//   if (i >= 4) return _cyan;
//   return _accent;
// }

// // Extra fields stored on the lead document.
// double _sentAmt(_Lead l) => double.tryParse(l.s('estimateSentAmount')) ?? 0;
// String _contractNote(_Lead l) => l.s('contractNote').trim();
// String _crewUid(_Lead l) => l.s('crewUid').trim();
// String _crewName(_Lead l) => l.s('crewName').trim();
// String _crewRole(_Lead l) => l.s('crewRole').trim();
// // pending | accepted | declined  (the crew app sets accepted / declined)
// String _crewStatus(_Lead l) {
//   final v = l.s('crewStatus').trim();
//   return v.isEmpty ? 'pending' : v;
// }

// String _userName(Map<String, dynamic> m) =>
//     (m['name'] ?? m['displayName'] ?? m['fullName'] ?? m['email'] ?? 'Unnamed')
//         .toString();

// /// A mandatory input that must be filled before a step can be completed.
// class _Req {
//   const _Req(this.label, this.ok, [this.value]);
//   final String label;
//   final bool ok;
//   final String? value;
// }

// /// Returns an error message if the lead may NOT move into [target], else null.
// Future<String?> _gate(_Store s, _Lead l, _StageDef target) async {
//   switch (target.key) {
//     case 'estimate_sent':
//       if (l.estimate <= 0) return 'Enter the estimate amount first.';
//       if (_sentAmt(l) <= 0) return 'Enter the amount sent to the customer.';
//       break;
//     case 'won':
//       if (l.contract <= 0) return 'Record the approved contract value first.';
//       if (_contractNote(l).isEmpty) return 'Add the contract details first.';
//       break;
//     case 'crew_assign':
//       if (_crewUid(l).isEmpty) {
//         return 'Assign a crew member or manager first.';
//       }
//       break;
//     case 'in_progress':
//       if (_crewUid(l).isEmpty) {
//         return 'Assign a crew member or manager first.';
//       }
//       if (_crewStatus(l) != 'accepted') {
//         return '${_crewName(l)} has not accepted the work yet.';
//       }
//       break;
//     case 'payment_review':
//       final snap = await s.db
//           .collection('leads')
//           .doc(l.id)
//           .collection('payments')
//           .get();
//       if (snap.docs.isEmpty) return 'Record at least one payment first.';
//       break;
//     case 'completed':
//       if (l.contract <= 0 || l.paid + 0.009 < l.contract) {
//         return 'Verified payments (${money(l.paid)}) must cover the full contract (${money(l.contract)}).';
//       }
//       break;
//   }
//   return null;
// }

// Future<void> _advanceStage(
//   BuildContext c,
//   _Store s,
//   _Lead l,
//   _StageDef target,
// ) async {
//   final err = await _gate(s, l, target);
//   if (!c.mounted) return;
//   if (err != null) {
//     _toast(c, err, error: true);
//     return;
//   }
//   await _guard(
//     c,
//     () => s.updateLead(
//       l,
//       {'status': target.key},
//       action: 'status',
//       message: 'Stage: ${_statusLabel(l.status)} → ${target.title}',
//       notifyTitle: 'Lead update: ${l.customer}',
//       notifyBody: 'Now "${target.title}"',
//     ),
//     '${target.title} ✓',
//   );
// }

// Future<void> _stepBack(BuildContext c, _Store s, _Lead l) async {
//   final i = _stageIndex(l.status);
//   if (i <= 0) return;
//   final ok = await showDialog<bool>(
//     context: c,
//     builder: (d) => AlertDialog(
//       backgroundColor: _bgMid,
//       title: const Text(
//         'Undo last step?',
//         style: TextStyle(color: Colors.white),
//       ),
//       content: Text(
//         'Move back from "${_stages[i].title}" to "${_stages[i - 1].title}".',
//         style: const TextStyle(color: Colors.white70),
//       ),
//       actions: [
//         TextButton(
//           onPressed: () => Navigator.pop(d, false),
//           child: const Text('Cancel'),
//         ),
//         FilledButton(
//           onPressed: () => Navigator.pop(d, true),
//           child: const Text('Undo'),
//         ),
//       ],
//     ),
//   );
//   if (ok != true || !c.mounted) return;
//   await _guard(
//     c,
//     () => s.updateLead(
//       l,
//       {'status': _stages[i - 1].key},
//       action: 'status',
//       message: 'Stage reverted: ${_stages[i].title} → ${_stages[i - 1].title}',
//     ),
//     'Reverted',
//   );
// }

// Future<void> _closeLead(BuildContext c, _Store s, _Lead l) async {
//   final r = await _form(
//     c,
//     'Close lead',
//     [
//       const _F(
//         'status',
//         'Reason type',
//         initial: 'lost',
//         options: {
//           'lost': 'Lost (customer went elsewhere)',
//           'rejected': 'Rejected (not a fit)',
//         },
//       ),
//       const _F('note', 'Reason (shown to the rep)', lines: 2),
//     ],
//     confirm: 'Close lead',
//     color: _red,
//   );
//   if (r == null || !c.mounted) return;
//   await _guard(
//     c,
//     () => s.updateLead(
//       l,
//       {'status': r['status']!, 'lostReason': r['note'] ?? ''},
//       action: 'status',
//       message: 'Closed as ${r['status']}. ${r['note'] ?? ''}',
//       notifyTitle: 'Lead update: ${l.customer}',
//       notifyBody: 'Closed – ${r['note'] ?? ''}',
//     ),
//     'Lead closed',
//   );
// }

// // ---------------------------------------------------------
// // PAYMENT SCREEN (cash / offline now, online later)
// // ---------------------------------------------------------
// const _offlineMethods = {
//   'cash': 'Cash',
//   'check': 'Check',
//   'bank_transfer': 'Bank transfer (in person / wire)',
// };
// const _onlineMethods = {
//   'card': 'Credit / debit card',
//   'online_bank': 'Online bank payment',
//   'payment_link': 'Payment link / wallet',
// };

// Future<void> _paymentScreen(
//   BuildContext c,
//   _Store s,
//   _Lead l, {
//   bool offlineOnly = false,
// }) async {
//   if (l.contract <= 0) {
//     _toast(c, 'Record the contract value before adding payments.', error: true);
//     return;
//   }
//   final due = math.max(0, l.contract - l.paid).toDouble();
//   final amountCtl = TextEditingController(
//     text: due > 0 ? due.toStringAsFixed(2) : '',
//   );
//   final refCtl = TextEditingController();
//   var online = false;
//   var method = 'cash';
//   var date = DateTime.now();

//   final ok = await showDialog<bool>(
//     context: c,
//     builder: (d) => StatefulBuilder(
//       builder: (d, set) {
//         final methods = online ? _onlineMethods : _offlineMethods;
//         return Dialog(
//           backgroundColor: _bgMid,
//           insetPadding: const EdgeInsets.all(12),
//           shape: RoundedRectangleBorder(
//             borderRadius: BorderRadius.circular(24),
//             side: BorderSide(color: Colors.white.withOpacity(0.12)),
//           ),
//           child: ConstrainedBox(
//             constraints: const BoxConstraints(maxWidth: 480),
//             child: SingleChildScrollView(
//               padding: const EdgeInsets.all(20),
//               child: Column(
//                 mainAxisSize: MainAxisSize.min,
//                 crossAxisAlignment: CrossAxisAlignment.stretch,
//                 children: [
//                   Text(
//                     offlineOnly
//                         ? 'Record cash / offline payment'
//                         : 'Record customer payment',
//                     style: const TextStyle(
//                       color: Colors.white,
//                       fontSize: 19,
//                       fontWeight: FontWeight.w800,
//                     ),
//                   ),
//                   const SizedBox(height: 4),
//                   Text(
//                     'Contract ${money(l.contract)} • Verified ${money(l.paid)} • Due ${money(due)}',
//                     style: const TextStyle(
//                       color: Colors.white54,
//                       fontSize: 12.5,
//                     ),
//                   ),
//                   const SizedBox(height: 16),
//                   if (!offlineOnly) ...[
//                     SegmentedButton<bool>(
//                       segments: const [
//                         ButtonSegment(
//                           value: false,
//                           icon: Icon(Icons.payments_outlined),
//                           label: Text('Offline'),
//                         ),
//                         ButtonSegment(
//                           value: true,
//                           icon: Icon(Icons.language_rounded),
//                           label: Text('Online'),
//                         ),
//                       ],
//                       selected: {online},
//                       onSelectionChanged: (v) => set(() {
//                         online = v.first;
//                         method = (online ? _onlineMethods : _offlineMethods)
//                             .keys
//                             .first;
//                       }),
//                     ),
//                     const SizedBox(height: 14),
//                   ],
//                   DropdownButtonFormField<String>(
//                     value: method,
//                     isExpanded: true,
//                     dropdownColor: _bgMid,
//                     style: const TextStyle(color: Colors.white),
//                     decoration: const InputDecoration(labelText: 'Method'),
//                     items: [
//                       for (final e in methods.entries)
//                         DropdownMenuItem(value: e.key, child: Text(e.value)),
//                     ],
//                     onChanged: (v) => set(() => method = v ?? method),
//                   ),
//                   const SizedBox(height: 12),
//                   TextField(
//                     controller: amountCtl,
//                     keyboardType: const TextInputType.numberWithOptions(
//                       decimal: true,
//                     ),
//                     style: const TextStyle(color: Colors.white),
//                     decoration: const InputDecoration(
//                       labelText: 'Amount received',
//                       prefixText: '\$ ',
//                     ),
//                   ),
//                   const SizedBox(height: 12),
//                   TextField(
//                     controller: refCtl,
//                     style: const TextStyle(color: Colors.white),
//                     decoration: InputDecoration(
//                       labelText: online
//                           ? 'Transaction / reference ID'
//                           : 'Receipt / check number (optional)',
//                     ),
//                   ),
//                   const SizedBox(height: 12),
//                   OutlinedButton.icon(
//                     onPressed: () async {
//                       final p = await showDatePicker(
//                         context: d,
//                         initialDate: date,
//                         firstDate: DateTime(2020),
//                         lastDate: DateTime.now().add(const Duration(days: 1)),
//                       );
//                       if (p != null) set(() => date = p);
//                     },
//                     icon: const Icon(Icons.event_outlined, size: 18),
//                     label: Text('Date received: ${fmtDate(date)}'),
//                   ),
//                   const SizedBox(height: 8),
//                   const Text(
//                     'The payment is saved as unverified. It is confirmed in the "Payment cross-check" stage.',
//                     style: TextStyle(color: Colors.white38, fontSize: 11.5),
//                   ),
//                   const SizedBox(height: 16),
//                   Row(
//                     children: [
//                       Expanded(
//                         child: TextButton(
//                           onPressed: () => Navigator.pop(d, false),
//                           child: const Text('Cancel'),
//                         ),
//                       ),
//                       const SizedBox(width: 8),
//                       Expanded(
//                         child: FilledButton(
//                           onPressed: () => Navigator.pop(d, true),
//                           child: const Text('Record'),
//                         ),
//                       ),
//                     ],
//                   ),
//                 ],
//               ),
//             ),
//           ),
//         );
//       },
//     ),
//   );

//   final amt = double.tryParse(amountCtl.text.trim()) ?? 0;
//   final ref = refCtl.text.trim();
//   amountCtl.dispose();
//   refCtl.dispose();
//   if (ok != true || !c.mounted) return;
//   if (amt <= 0) {
//     _toast(c, 'Enter a valid amount.', error: true);
//     return;
//   }
//   await _guard(
//     c,
//     () => s.addPayment(
//       l,
//       amt,
//       method,
//       date,
//       '${online ? 'Online' : 'Offline'}${ref.isEmpty ? '' : ' • $ref'}',
//       false, // verified later in the cross-check stage
//     ),
//     'Payment recorded – awaiting cross-check',
//   );
// }

// // =========================================================
// // LEAD DETAIL  -> FULL SCREEN, RESPONSIVE, STEP BY STEP
// // =========================================================
// void _openLead(BuildContext c, _Store s, String id) {
//   Navigator.of(c).push(
//     MaterialPageRoute(
//       fullscreenDialog: true,
//       builder: (_) => _LeadDetail(s, id),
//     ),
//   );
// }

// class _LeadDetail extends StatefulWidget {
//   const _LeadDetail(this.s, this.id);
//   final _Store s;
//   final String id;

//   @override
//   State<_LeadDetail> createState() => _LeadDetailState();
// }

// class _LeadDetailState extends State<_LeadDetail> {
//   _Store get s => widget.s;

//   int _view = 0; // step currently shown on screen
//   bool _inited = false;
//   final _commentCtl = TextEditingController();
//   final _stepScroll = ScrollController();

//   @override
//   void dispose() {
//     _commentCtl.dispose();
//     _stepScroll.dispose();
//     super.dispose();
//   }

//   // ---------- actions ----------
//   Future<void> _assign(BuildContext c, _Lead l) async {
//     final opts = {'': 'Unassigned', for (final e in s.estimators) e: e};
//     final r = await _form(
//       c,
//       'Assign lead',
//       [
//         if (s.estimators.isEmpty)
//           _F(
//             'who',
//             'Estimator / project manager name',
//             initial: l.assigned,
//             required: false,
//           )
//         else
//           _F('who', 'Assign to', initial: l.assigned, options: opts),
//       ],
//       message: s.estimators.isEmpty
//           ? 'Tip: add your team under Promos & settings to pick from a list.'
//           : null,
//     );
//     if (r == null || !c.mounted) return;
//     final who = r['who'] ?? '';
//     await _guard(
//       c,
//       () => s.updateLead(
//         l,
//         {'assignedToName': who},
//         action: 'assigned',
//         message: who.isEmpty ? 'Unassigned' : 'Assigned to $who',
//         notifyTitle: who.isEmpty ? null : 'Lead update: ${l.customer}',
//         notifyBody: who.isEmpty ? null : '$who is now handling this lead.',
//       ),
//       'Assignment saved',
//     );
//   }

//   /// Mandatory form for the "Estimate sent" step.
//   Future<void> _estimateForm(BuildContext c, _Lead l) async {
//     final r = await _form(c, 'Estimate details', [
//       _F(
//         'est',
//         'Estimate amount (total quoted)',
//         initial: l.estimate > 0 ? l.estimate.toStringAsFixed(2) : '',
//         number: true,
//       ),
//       _F(
//         'sent',
//         'Amount sent to the customer',
//         initial: _sentAmt(l) > 0 ? _sentAmt(l).toStringAsFixed(2) : '',
//         number: true,
//       ),
//       _F(
//         'enote',
//         'Notes (optional)',
//         initial: l.s('estimateNote'),
//         lines: 2,
//         required: false,
//       ),
//     ], message: 'Both amounts are required before moving to the next step.');
//     if (r == null || !c.mounted) return;
//     final est = double.tryParse(r['est'] ?? '') ?? 0;
//     final sent = double.tryParse(r['sent'] ?? '') ?? 0;
//     if (est <= 0 || sent <= 0) {
//       _toast(
//         c,
//         'Estimate and sent amount must be greater than zero.',
//         error: true,
//       );
//       return;
//     }
//     await _guard(
//       c,
//       () => s.updateLead(
//         l,
//         {
//           'estimateAmount': est,
//           'estimateSentAmount': sent,
//           'estimateNote': r['enote'] ?? '',
//         },
//         action: 'financials',
//         message: 'Estimate ${money(est)} • Sent ${money(sent)}',
//       ),
//       'Estimate saved',
//     );
//   }

//   /// Mandatory form for the "Contract approved" step.
//   Future<void> _contractForm(BuildContext c, _Lead l) async {
//     final r = await _form(c, 'Approved contract', [
//       _F(
//         'cv',
//         'Approved contract value',
//         initial: l.contract > 0 ? l.contract.toStringAsFixed(2) : '',
//         number: true,
//       ),
//       _F(
//         'cnote',
//         'Contract details / scope of work',
//         initial: _contractNote(l),
//         lines: 3,
//       ),
//     ], message: 'Commission is calculated from the approved contract value.');
//     if (r == null || !c.mounted) return;
//     final cv = double.tryParse(r['cv'] ?? '') ?? 0;
//     if (cv <= 0) {
//       _toast(c, 'Contract value must be greater than zero.', error: true);
//       return;
//     }
//     await _guard(
//       c,
//       () => s.updateLead(
//         l,
//         {'contractValue': cv, 'contractNote': r['cnote'] ?? ''},
//         action: 'financials',
//         message: 'Contract value ${money(cv)}. ${r['cnote'] ?? ''}',
//         notifyTitle: cv != l.contract
//             ? 'Contract approved: ${l.customer}'
//             : null,
//         notifyBody: cv != l.contract
//             ? 'Contract value ${money(cv, cents: false)}. Commission is tracked in your Commissions tab.'
//             : null,
//       ),
//       'Contract saved',
//     );
//   }

//   Future<void> _financials(BuildContext c, _Lead l) async {
//     final r = await _form(c, 'Estimate & contract', [
//       _F(
//         'est',
//         'Estimate amount',
//         initial: l.estimate > 0 ? l.estimate.toStringAsFixed(2) : '',
//         number: true,
//         required: false,
//       ),
//       _F(
//         'cv',
//         'Approved contract value',
//         initial: l.contract > 0 ? l.contract.toStringAsFixed(2) : '',
//         number: true,
//         required: false,
//       ),
//     ], message: 'Commission is calculated from the approved contract value.');
//     if (r == null || !c.mounted) return;
//     final est = double.tryParse(r['est'] ?? '') ?? 0;
//     final cv = double.tryParse(r['cv'] ?? '') ?? 0;
//     await _guard(
//       c,
//       () => s.updateLead(
//         l,
//         {'estimateAmount': est, 'contractValue': cv},
//         action: 'financials',
//         message: 'Estimate ${money(est)} • Contract value ${money(cv)}',
//         notifyTitle: cv != l.contract && cv > 0
//             ? 'Contract approved: ${l.customer}'
//             : null,
//         notifyBody: cv > 0
//             ? 'Contract value ${money(cv, cents: false)}. Commission is tracked in your Commissions tab.'
//             : null,
//       ),
//       'Saved',
//     );
//   }

//   // ---------- crew / manager assignment ----------
//   // Roles that can receive work (matched case-insensitively, so
//   // 'Crew', 'CREW' or 'crew member' all work).
//   static bool _isTeamRole(String r) {
//     final x = r.toLowerCase().trim();
//     if (x.isEmpty) return false;
//     return x.contains('crew') ||
//         x.contains('manager') ||
//         x.contains('team') ||
//         x.contains('staff') ||
//         x.contains('worker') ||
//         x.contains('technician') ||
//         x == 'user';
//   }

//   static String _roleKey(String r) {
//     final x = r.toLowerCase().trim();
//     if (x.contains('crew')) return 'crew';
//     if (x.contains('manager')) return 'manager';
//     return 'user';
//   }

//   Future<Map<String, String>?> _pickCrew(BuildContext c) {
//     // Load users once; filter on the device so role spelling / case in
//     // Firestore does not matter.
//     final fut = s.db.collection('users').limit(500).get();
//     var filter = 'all';
//     var query = '';
//     return showDialog<Map<String, String>>(
//       context: c,
//       builder: (d) => StatefulBuilder(
//         builder: (d, set) => Dialog(
//           backgroundColor: _bgMid,
//           insetPadding: const EdgeInsets.all(12),
//           shape: RoundedRectangleBorder(
//             borderRadius: BorderRadius.circular(24),
//             side: BorderSide(color: Colors.white.withOpacity(0.12)),
//           ),
//           child: ConstrainedBox(
//             constraints: BoxConstraints(
//               maxWidth: 520,
//               maxHeight: MediaQuery.of(d).size.height * 0.85,
//             ),
//             child: Padding(
//               padding: const EdgeInsets.all(16),
//               child: Column(
//                 mainAxisSize: MainAxisSize.min,
//                 crossAxisAlignment: CrossAxisAlignment.stretch,
//                 children: [
//                   const Text(
//                     'Assign work to',
//                     style: TextStyle(
//                       color: Colors.white,
//                       fontSize: 19,
//                       fontWeight: FontWeight.w800,
//                     ),
//                   ),
//                   const SizedBox(height: 10),
//                   TextField(
//                     style: const TextStyle(color: Colors.white),
//                     decoration: const InputDecoration(
//                       labelText: 'Search name or email',
//                       prefixIcon: Icon(Icons.search),
//                     ),
//                     onChanged: (v) => set(() => query = v.trim().toLowerCase()),
//                   ),
//                   const SizedBox(height: 8),
//                   Wrap(
//                     spacing: 8,
//                     runSpacing: 4,
//                     children: [
//                       for (final r in ['all', 'crew', 'manager', 'user'])
//                         ChoiceChip(
//                           label: Text(
//                             r == 'all'
//                                 ? 'All'
//                                 : r[0].toUpperCase() + r.substring(1),
//                           ),
//                           selected: filter == r,
//                           onSelected: (_) => set(() => filter = r),
//                         ),
//                     ],
//                   ),
//                   const SizedBox(height: 8),
//                   Flexible(
//                     child: FutureBuilder<QuerySnapshot<Map<String, dynamic>>>(
//                       future: fut,
//                       builder: (_, snap) {
//                         if (snap.hasError) {
//                           return Padding(
//                             padding: const EdgeInsets.all(12),
//                             child: Text(
//                               'Could not load team: ${snap.error}',
//                               style: const TextStyle(color: Colors.white70),
//                             ),
//                           );
//                         }
//                         if (!snap.hasData) {
//                           return const Padding(
//                             padding: EdgeInsets.all(24),
//                             child: Center(child: CircularProgressIndicator()),
//                           );
//                         }
//                         final all = snap.data!.docs;
//                         final team = all
//                             .where(
//                               (e) => _isTeamRole(
//                                 (e.data()['role'] ?? '').toString(),
//                               ),
//                             )
//                             .toList();
//                         final docs = team.where((e) {
//                           final m = e.data();
//                           final rk = _roleKey((m['role'] ?? '').toString());
//                           if (filter != 'all' && rk != filter) return false;
//                           if (query.isEmpty) return true;
//                           return _userName(m).toLowerCase().contains(query) ||
//                               (m['email'] ?? '')
//                                   .toString()
//                                   .toLowerCase()
//                                   .contains(query);
//                         }).toList();
//                         if (docs.isEmpty) {
//                           final counts = <String, int>{};
//                           for (final e in all) {
//                             final r = (e.data()['role'] ?? '').toString();
//                             final k = r.isEmpty ? '(no role)' : r;
//                             counts[k] = (counts[k] ?? 0) + 1;
//                           }
//                           final summary = counts.entries
//                               .map((e) => '${e.key} (${e.value})')
//                               .join(', ');
//                           return Padding(
//                             padding: const EdgeInsets.all(12),
//                             child: Column(
//                               mainAxisSize: MainAxisSize.min,
//                               crossAxisAlignment: CrossAxisAlignment.start,
//                               children: [
//                                 const Text(
//                                   'No team members found.',
//                                   style: TextStyle(
//                                     color: Colors.white70,
//                                     fontWeight: FontWeight.w700,
//                                   ),
//                                 ),
//                                 const SizedBox(height: 6),
//                                 Text(
//                                   'Users loaded: ${all.length}. Roles found: ${summary.isEmpty ? 'none' : summary}.',
//                                   style: const TextStyle(
//                                     color: Colors.white54,
//                                     fontSize: 12,
//                                   ),
//                                 ),
//                                 const SizedBox(height: 4),
//                                 const Text(
//                                   'Set a user role to crew, manager or user in Firestore (users > role) to list them here.',
//                                   style: TextStyle(
//                                     color: Colors.white38,
//                                     fontSize: 12,
//                                   ),
//                                 ),
//                               ],
//                             ),
//                           );
//                         }
//                         return ListView(
//                           shrinkWrap: true,
//                           children: [
//                             for (final u in docs)
//                               ListTile(
//                                 leading: const CircleAvatar(
//                                   child: Icon(Icons.person_outline),
//                                 ),
//                                 title: Text(
//                                   _userName(u.data()),
//                                   style: const TextStyle(color: Colors.white),
//                                 ),
//                                 subtitle: Text(
//                                   '${(u.data()['role'] ?? '').toString()}'
//                                   '${(u.data()['email'] ?? '').toString().isEmpty ? '' : ' • ${u.data()['email']}'}',
//                                   style: const TextStyle(color: Colors.white54),
//                                 ),
//                                 onTap: () => Navigator.pop(d, {
//                                   'uid': u.id,
//                                   'name': _userName(u.data()),
//                                   'role': (u.data()['role'] ?? '')
//                                       .toString()
//                                       .toLowerCase()
//                                       .trim(),
//                                 }),
//                               ),
//                           ],
//                         );
//                       },
//                     ),
//                   ),
//                   TextButton(
//                     onPressed: () => Navigator.pop(d),
//                     child: const Text('Cancel'),
//                   ),
//                 ],
//               ),
//             ),
//           ),
//         ),
//       ),
//     );
//   }

//   Future<void> _assignCrew(BuildContext c, _Lead l) async {
//     final p = await _pickCrew(c);
//     if (p == null || !c.mounted) return;
//     await _guard(
//       c,
//       () => s.updateLead(
//         l,
//         {
//           'crewUid': p['uid']!,
//           'crewName': p['name']!,
//           'crewRole': p['role']!,
//           'crewStatus': 'pending',
//         },
//         action: 'assigned',
//         message:
//             'Work assigned to ${p['name']} (${p['role']}) - awaiting acceptance',
//       ),
//       'Work sent to ${p['name']}',
//     );
//   }

//   Future<void> _acceptOverride(BuildContext c, _Lead l) async {
//     final ok = await showDialog<bool>(
//       context: c,
//       builder: (d) => AlertDialog(
//         backgroundColor: _bgMid,
//         title: const Text(
//           'Mark as accepted?',
//           style: TextStyle(color: Colors.white),
//         ),
//         content: Text(
//           'Confirm that ${_crewName(l)} has accepted this work. Normally they accept it themselves in their app.',
//           style: const TextStyle(color: Colors.white70),
//         ),
//         actions: [
//           TextButton(
//             onPressed: () => Navigator.pop(d, false),
//             child: const Text('Cancel'),
//           ),
//           FilledButton(
//             onPressed: () => Navigator.pop(d, true),
//             child: const Text('Mark accepted'),
//           ),
//         ],
//       ),
//     );
//     if (ok != true || !c.mounted) return;
//     await _guard(
//       c,
//       () => s.updateLead(
//         l,
//         {'crewStatus': 'accepted'},
//         action: 'assigned',
//         message: '${_crewName(l)} accepted the work (confirmed by admin)',
//       ),
//       'Marked as accepted',
//     );
//   }

//   Future<void> _sendComment(_Lead l, _StageDef st) async {
//     final t = _commentCtl.text.trim();
//     if (t.isEmpty) return;
//     _commentCtl.clear();
//     FocusScope.of(context).unfocus();
//     await _guard(
//       context,
//       () => s.addNote(l, '[${st.title}] $t'),
//       'Comment added',
//     );
//   }

//   Future<void> _continueFrom(_Lead l, _StageDef st, int idx) async {
//     await _advanceStage(context, s, l, st);
//     if (!mounted) return;
//     final now = s.lead(widget.id);
//     if (now != null && _stageIndex(now.status) >= idx) {
//       _goTo(math.min(idx + 1, _stages.length - 1));
//     }
//   }

//   void _goTo(int i) {
//     setState(() => _view = i);
//     if (_stepScroll.hasClients) {
//       _stepScroll.animateTo(
//         math.max(0.0, i * 96.0 - 120),
//         duration: const Duration(milliseconds: 300),
//         curve: Curves.easeOut,
//       );
//     }
//   }

//   // ---------- mandatory requirements per step ----------
//   List<_Req> _reqs(_Lead l, _StageDef st) {
//     switch (st.key) {
//       case 'estimate_sent':
//         return [
//           _Req(
//             'Estimate amount',
//             l.estimate > 0,
//             l.estimate > 0 ? money(l.estimate) : null,
//           ),
//           _Req(
//             'Amount sent to customer',
//             _sentAmt(l) > 0,
//             _sentAmt(l) > 0 ? money(_sentAmt(l)) : null,
//           ),
//         ];
//       case 'won':
//         return [
//           _Req(
//             'Approved contract value',
//             l.contract > 0,
//             l.contract > 0 ? money(l.contract) : null,
//           ),
//           _Req(
//             'Contract details / scope',
//             _contractNote(l).isNotEmpty,
//             _contractNote(l).isEmpty ? null : 'Added',
//           ),
//         ];
//       case 'crew_assign':
//         return [
//           _Req(
//             'Crew member / manager assigned',
//             _crewUid(l).isNotEmpty,
//             _crewUid(l).isEmpty ? null : '${_crewName(l)} (${_crewRole(l)})',
//           ),
//         ];
//       case 'in_progress':
//         return [
//           _Req(
//             _crewUid(l).isEmpty
//                 ? 'Work accepted by crew'
//                 : 'Work accepted by ${_crewName(l)}',
//             _crewUid(l).isNotEmpty && _crewStatus(l) == 'accepted',
//             _crewUid(l).isEmpty ? 'Not assigned' : _crewStatus(l),
//           ),
//         ];
//     }
//     return const [];
//   }

//   Future<void> _fill(_Lead l, _StageDef st) async {
//     switch (st.key) {
//       case 'estimate_sent':
//         return _estimateForm(context, l);
//       case 'won':
//         return _contractForm(context, l);
//       case 'crew_assign':
//         return _assignCrew(context, l);
//       case 'in_progress':
//         if (_crewUid(l).isEmpty) return _assignCrew(context, l);
//         return _acceptOverride(context, l);
//     }
//   }

//   // ---------- build ----------
//   @override
//   Widget build(BuildContext context) => ListenableBuilder(
//     listenable: s,
//     builder: (context, _) {
//       final l = s.lead(widget.id);
//       if (l == null) {
//         return Scaffold(
//           backgroundColor: _bgMid,
//           appBar: AppBar(backgroundColor: Colors.transparent),
//           body: const _Empty(Icons.search_off, 'Lead not found.'),
//         );
//       }
//       final cur = _stageIndex(l.status);
//       final closed = cur < 0;
//       if (!_inited) {
//         _inited = true;
//         _view = closed ? 0 : cur;
//       }
//       final last = _stages.length - 1;
//       final maxView = closed ? last : math.min(cur + 1, last);
//       if (_view > maxView) _view = maxView;
//       final st = _stages[_view];
//       final reqs = _reqs(l, st);

//       return Scaffold(
//         backgroundColor: _bgMid,
//         appBar: AppBar(
//           backgroundColor: _bgMid,
//           elevation: 0,
//           titleSpacing: 0,
//           leading: IconButton(
//             icon: const Icon(Icons.close, color: Colors.white70),
//             onPressed: () => Navigator.of(context).pop(),
//           ),
//           title: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               Text(
//                 l.customer,
//                 maxLines: 1,
//                 overflow: TextOverflow.ellipsis,
//                 style: const TextStyle(
//                   color: Colors.white,
//                   fontSize: 18,
//                   fontWeight: FontWeight.w800,
//                 ),
//               ),
//               Text(
//                 _statusLabel(l.status),
//                 maxLines: 1,
//                 overflow: TextOverflow.ellipsis,
//                 style: TextStyle(
//                   color: _statusColor(l.status),
//                   fontSize: 12,
//                   fontWeight: FontWeight.w700,
//                 ),
//               ),
//             ],
//           ),
//           actions: [
//             if (!closed)
//               PopupMenuButton<String>(
//                 color: _bgMid,
//                 iconColor: Colors.white70,
//                 onSelected: (v) {
//                   if (v == 'undo') _stepBack(context, s, l);
//                   if (v == 'close') _closeLead(context, s, l);
//                 },
//                 itemBuilder: (_) => [
//                   if (cur > 0)
//                     const PopupMenuItem(
//                       value: 'undo',
//                       child: Text(
//                         'Undo last step',
//                         style: TextStyle(color: Colors.white),
//                       ),
//                     ),
//                   const PopupMenuItem(
//                     value: 'close',
//                     child: Text(
//                       'Close as lost / rejected',
//                       style: TextStyle(color: Colors.white),
//                     ),
//                   ),
//                 ],
//               ),
//           ],
//         ),
//         body: Column(
//           children: [
//             _stepper(l, cur, closed, maxView),
//             const Divider(color: Colors.white12, height: 1),
//             Expanded(
//               child: LayoutBuilder(
//                 builder: (context, box) {
//                   final w = box.maxWidth;
//                   final wide = w >= 980;
//                   final pad = w < 600 ? 12.0 : 16.0;
//                   return Center(
//                     child: ConstrainedBox(
//                       constraints: BoxConstraints(maxWidth: wide ? 1100 : 860),
//                       child: AnimatedSwitcher(
//                         duration: const Duration(milliseconds: 220),
//                         child: SingleChildScrollView(
//                           key: ValueKey('step-$_view'),
//                           padding: EdgeInsets.all(pad),
//                           child: Column(
//                             crossAxisAlignment: CrossAxisAlignment.stretch,
//                             children: [
//                               _stepBanner(l, st, _view, cur, closed),
//                               if (reqs.isNotEmpty) ...[
//                                 const SizedBox(height: 12),
//                                 _reqCard(l, st, reqs, closed),
//                               ],
//                               const SizedBox(height: 12),
//                               _layoutCards(_stepBody(l, st), wide),
//                               const SizedBox(height: 12),
//                               _comments(l, st),
//                               const SizedBox(height: 24),
//                             ],
//                           ),
//                         ),
//                       ),
//                     ),
//                   );
//                 },
//               ),
//             ),
//             _bottomBar(l, st, cur, closed, reqs),
//           ],
//         ),
//       );
//     },
//   );

//   // ---------- responsive card layout ----------
//   Widget _layoutCards(List<Widget> items, bool wide) {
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
//     final left = <Widget>[], right = <Widget>[];
//     for (var i = 0; i < items.length; i++) {
//       (i.isEven ? left : right).add(items[i]);
//     }
//     return Row(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Expanded(child: col(left)),
//         const SizedBox(width: 12),
//         Expanded(child: col(right)),
//       ],
//     );
//   }

//   // ---------- top stepper ----------
//   Widget _stepper(_Lead l, int cur, bool closed, int maxView) {
//     final done = closed ? 0.0 : (cur + 1) / _stages.length;
//     return Container(
//       color: Colors.black.withOpacity(0.15),
//       padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
//       child: Column(
//         children: [
//           Row(
//             children: [
//               Expanded(
//                 child: ClipRRect(
//                   borderRadius: BorderRadius.circular(8),
//                   child: LinearProgressIndicator(
//                     value: done,
//                     minHeight: 6,
//                     backgroundColor: Colors.white12,
//                     valueColor: AlwaysStoppedAnimation<Color>(
//                       closed ? _red : _green,
//                     ),
//                   ),
//                 ),
//               ),
//               const SizedBox(width: 10),
//               Text(
//                 closed ? 'Closed' : '${(done * 100).round()}%',
//                 style: const TextStyle(
//                   color: Colors.white70,
//                   fontWeight: FontWeight.w700,
//                 ),
//               ),
//             ],
//           ),
//           const SizedBox(height: 10),
//           LayoutBuilder(
//             builder: (_, b) {
//               final fits = b.maxWidth >= _stages.length * 96;
//               if (fits) {
//                 // Wide screens: spread all steps evenly, no scrolling.
//                 return Row(
//                   children: [
//                     for (var i = 0; i < _stages.length; i++)
//                       Expanded(child: _stepChip(i, cur, closed, maxView)),
//                   ],
//                 );
//               }
//               return SingleChildScrollView(
//                 controller: _stepScroll,
//                 scrollDirection: Axis.horizontal,
//                 child: Row(
//                   children: [
//                     for (var i = 0; i < _stages.length; i++)
//                       _stepChip(i, cur, closed, maxView, width: 88),
//                   ],
//                 ),
//               );
//             },
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _stepChip(int i, int cur, bool closed, int maxView, {double? width}) {
//     final st = _stages[i];
//     final isDone = !closed && i <= cur;
//     final isNext = !closed && i == cur + 1;
//     final selected = i == _view;
//     final locked = i > maxView;
//     final color = isDone ? _green : (isNext ? _accent : Colors.white24);
//     return InkWell(
//       borderRadius: BorderRadius.circular(12),
//       onTap: locked
//           ? () => _toast(
//               context,
//               'Complete the previous step first.',
//               error: true,
//             )
//           : () => _goTo(i),
//       child: SizedBox(
//         width: width,
//         child: Column(
//           children: [
//             Row(
//               children: [
//                 Expanded(
//                   child: Container(
//                     height: 2,
//                     color: i == 0
//                         ? Colors.transparent
//                         : (i <= cur && !closed ? _green : Colors.white12),
//                   ),
//                 ),
//                 AnimatedContainer(
//                   duration: const Duration(milliseconds: 200),
//                   width: selected ? 36 : 30,
//                   height: selected ? 36 : 30,
//                   decoration: BoxDecoration(
//                     shape: BoxShape.circle,
//                     color: isDone
//                         ? _green
//                         : (isNext ? _accent.withOpacity(0.2) : Colors.white10),
//                     border: Border.all(
//                       color: selected ? Colors.white : color,
//                       width: selected ? 2.5 : 2,
//                     ),
//                   ),
//                   child: Icon(
//                     isDone
//                         ? Icons.check_rounded
//                         : (locked ? Icons.lock_outline_rounded : st.icon),
//                     size: 16,
//                     color: isDone ? Colors.black87 : color,
//                   ),
//                 ),
//                 Expanded(
//                   child: Container(
//                     height: 2,
//                     color: i == _stages.length - 1
//                         ? Colors.transparent
//                         : (i < cur && !closed ? _green : Colors.white12),
//                   ),
//                 ),
//               ],
//             ),
//             const SizedBox(height: 6),
//             Text(
//               st.title,
//               maxLines: 2,
//               textAlign: TextAlign.center,
//               overflow: TextOverflow.ellipsis,
//               style: TextStyle(
//                 fontSize: 11,
//                 height: 1.2,
//                 fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
//                 color: selected
//                     ? Colors.white
//                     : (locked ? Colors.white30 : Colors.white70),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   // ---------- step banner ----------
//   Widget _stepBanner(_Lead l, _StageDef st, int i, int cur, bool closed) {
//     final isDone = !closed && i <= cur;
//     final color = closed ? _red : (isDone ? _green : _accent);
//     return Container(
//       padding: const EdgeInsets.all(16),
//       decoration: BoxDecoration(
//         color: color.withOpacity(0.10),
//         borderRadius: BorderRadius.circular(18),
//         border: Border.all(color: color.withOpacity(0.45)),
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Row(
//             children: [
//               Icon(st.icon, color: color, size: 28),
//               const SizedBox(width: 12),
//               Expanded(
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Text(
//                       'STEP ${i + 1} OF ${_stages.length}',
//                       style: const TextStyle(
//                         color: Colors.white54,
//                         fontSize: 11,
//                         letterSpacing: 1.2,
//                         fontWeight: FontWeight.w700,
//                       ),
//                     ),
//                     const SizedBox(height: 2),
//                     Text(
//                       st.title,
//                       style: const TextStyle(
//                         color: Colors.white,
//                         fontSize: 20,
//                         fontWeight: FontWeight.w800,
//                       ),
//                     ),
//                     const SizedBox(height: 2),
//                     Text(
//                       st.hint,
//                       style: const TextStyle(
//                         color: Colors.white60,
//                         fontSize: 12.5,
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//               if (isDone) ...[const SizedBox(width: 8), _Pill('Done', _green)],
//             ],
//           ),
//           if (closed) ...[
//             const SizedBox(height: 10),
//             Text(
//               'This lead is ${_statusLabel(l.status)}. ${l.s('lostReason')}',
//               style: const TextStyle(color: Colors.white70),
//             ),
//           ],
//         ],
//       ),
//     );
//   }

//   // ---------- mandatory inputs card ----------
//   Widget _reqCard(_Lead l, _StageDef st, List<_Req> reqs, bool closed) {
//     final allOk = reqs.every((r) => r.ok);
//     final color = allOk ? _green : _amber;
//     return Container(
//       padding: const EdgeInsets.all(14),
//       decoration: BoxDecoration(
//         color: color.withOpacity(0.08),
//         borderRadius: BorderRadius.circular(16),
//         border: Border.all(color: color.withOpacity(0.4)),
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.stretch,
//         children: [
//           Row(
//             children: [
//               Icon(
//                 allOk ? Icons.check_circle_outline : Icons.error_outline,
//                 color: color,
//                 size: 20,
//               ),
//               const SizedBox(width: 8),
//               Expanded(
//                 child: Text(
//                   allOk
//                       ? 'Required details complete'
//                       : 'Required before you can continue',
//                   style: TextStyle(
//                     color: color,
//                     fontWeight: FontWeight.w800,
//                     fontSize: 14,
//                   ),
//                 ),
//               ),
//               if (!closed)
//                 TextButton.icon(
//                   onPressed: () => _fill(l, st),
//                   icon: Icon(
//                     allOk ? Icons.edit_outlined : Icons.edit_note,
//                     size: 16,
//                   ),
//                   label: Text(allOk ? 'Edit' : 'Fill now'),
//                 ),
//             ],
//           ),
//           const SizedBox(height: 6),
//           for (final r in reqs)
//             Padding(
//               padding: const EdgeInsets.symmetric(vertical: 3),
//               child: Row(
//                 children: [
//                   Icon(
//                     r.ok
//                         ? Icons.check_circle_rounded
//                         : Icons.radio_button_unchecked,
//                     size: 18,
//                     color: r.ok ? _green : Colors.white38,
//                   ),
//                   const SizedBox(width: 8),
//                   Expanded(
//                     child: Text(
//                       r.label,
//                       style: const TextStyle(color: Colors.white70),
//                     ),
//                   ),
//                   if (r.value != null)
//                     Flexible(
//                       child: Text(
//                         r.value!,
//                         overflow: TextOverflow.ellipsis,
//                         style: const TextStyle(
//                           color: Colors.white,
//                           fontWeight: FontWeight.w700,
//                         ),
//                       ),
//                     ),
//                 ],
//               ),
//             ),
//         ],
//       ),
//     );
//   }

//   // ---------- step bodies ----------
//   List<Widget> _stepBody(_Lead l, _StageDef st) {
//     switch (st.key) {
//       case 'submitted':
//         return [
//           _customerCard(l),
//           _jobCard(l),
//           if (l.photos.isNotEmpty) _photosCard(l),
//           _assignCard(l),
//         ];
//       case 'contacted':
//         return [_customerCard(l), _assignCard(l)];
//       case 'estimate_scheduled':
//         return [_assignCard(l), _customerCard(l), _jobCard(l)];
//       case 'estimate_sent':
//         return [_financialCard(l), _jobCard(l)];
//       case 'won':
//         return [_financialCard(l), _commissionCard(l)];
//       case 'crew_assign':
//         return [_crewCard(l), _jobCard(l), _customerCard(l)];
//       case 'in_progress':
//         return [_crewCard(l), _jobCard(l)];
//       case 'work_completed':
//         return [_jobCard(l), if (l.photos.isNotEmpty) _photosCard(l)];
//       case 'payment_pending':
//         return [_financialCard(l), _payChooser(l), _paymentsCard(l)];
//       case 'payment_review':
//         return [_financialCard(l), _paymentsCard(l)];
//       case 'completed':
//       default:
//         return [
//           _financialCard(l),
//           _paymentsCard(l),
//           _commissionCard(l),
//           _historyCard(l),
//         ];
//     }
//   }

//   Widget _crewCard(_Lead l) {
//     final has = _crewUid(l).isNotEmpty;
//     final cs = _crewStatus(l);
//     final color = cs == 'accepted'
//         ? _green
//         : (cs == 'declined' ? _red : _amber);
//     final label = cs == 'accepted'
//         ? 'Accepted'
//         : (cs == 'declined' ? 'Declined' : 'Awaiting acceptance');
//     return _Card(
//       title: 'Crew / manager assignment',
//       icon: Icons.groups_outlined,
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.stretch,
//         children: [
//           if (!has)
//             const Text(
//               'No one assigned yet. Pick a crew member, manager or user. The job is sent to them and they must accept it.',
//               style: TextStyle(color: Colors.white54, height: 1.4),
//             )
//           else ...[
//             _KV('Assigned to', _crewName(l)),
//             _KV('Role', _crewRole(l).isEmpty ? '—' : _crewRole(l)),
//             Align(alignment: Alignment.centerLeft, child: _Pill(label, color)),
//           ],
//           const SizedBox(height: 10),
//           Wrap(
//             spacing: 8,
//             runSpacing: 8,
//             children: [
//               _Btn(
//                 has ? 'Reassign' : 'Assign work',
//                 Icons.group_add_outlined,
//                 _cyan,
//                 () => _assignCrew(context, l),
//                 filled: !has,
//               ),
//               if (has && cs != 'accepted')
//                 _Btn(
//                   'Mark accepted (admin)',
//                   Icons.how_to_reg_outlined,
//                   _green,
//                   () => _acceptOverride(context, l),
//                 ),
//             ],
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _customerCard(_Lead l) => _Card(
//     title: 'Customer',
//     icon: Icons.person_outline,
//     child: Column(
//       children: [
//         _KV('Phone', l.phone, onCopy: true),
//         _KV('Email', l.email.isEmpty ? '—' : l.email, onCopy: true),
//         _KV('Address', l.address, onCopy: true),
//         const Padding(
//           padding: EdgeInsets.only(top: 4),
//           child: Align(
//             alignment: Alignment.centerLeft,
//             child: Text(
//               'Long-press a value to copy',
//               style: TextStyle(color: Colors.white30, fontSize: 11),
//             ),
//           ),
//         ),
//       ],
//     ),
//   );

//   Widget _jobCard(_Lead l) => _Card(
//     title: 'Job details',
//     icon: Icons.handyman_outlined,
//     child: Column(
//       children: [
//         _KV('Service', l.service),
//         _KV('Customer budget', l.budget),
//         _KV('Submitted', fmtDate(l.created)),
//         _KV(
//           'Rep',
//           '${s.repLabel(l.repUid, l.repName)}${l.repId.isEmpty ? '' : '  (${l.repId})'}',
//         ),
//         if (l.desc.isNotEmpty) ...[
//           const Divider(color: Colors.white12),
//           Align(
//             alignment: Alignment.centerLeft,
//             child: Text(
//               l.desc,
//               style: const TextStyle(color: Colors.white70, height: 1.4),
//             ),
//           ),
//         ],
//         if (l.s('lostReason').isNotEmpty)
//           _KV(
//             'Closed reason',
//             l.s('lostReason'),
//             color: const Color(0xFFFFB4B4),
//           ),
//       ],
//     ),
//   );

//   Widget _photosCard(_Lead l) => _Card(
//     title: 'Photos (${l.photos.length})',
//     icon: Icons.photo_library_outlined,
//     child: SizedBox(
//       height: 120,
//       child: ListView(
//         scrollDirection: Axis.horizontal,
//         children: [
//           for (final u in l.photos)
//             Padding(
//               padding: const EdgeInsets.only(right: 8),
//               child: GestureDetector(
//                 onTap: () => showDialog(
//                   context: context,
//                   builder: (_) => Dialog(
//                     backgroundColor: Colors.black,
//                     child: InteractiveViewer(child: Image.network(u)),
//                   ),
//                 ),
//                 child: ClipRRect(
//                   borderRadius: BorderRadius.circular(12),
//                   child: Image.network(
//                     u,
//                     width: 150,
//                     height: 120,
//                     fit: BoxFit.cover,
//                   ),
//                 ),
//               ),
//             ),
//         ],
//       ),
//     ),
//   );

//   Widget _assignCard(_Lead l) => _Card(
//     title: 'Assignment',
//     icon: Icons.person_add_alt_1_outlined,
//     child: Wrap(
//       alignment: WrapAlignment.spaceBetween,
//       crossAxisAlignment: WrapCrossAlignment.center,
//       spacing: 12,
//       runSpacing: 8,
//       children: [
//         ConstrainedBox(
//           constraints: const BoxConstraints(minWidth: 180, maxWidth: 420),
//           child: _KV(
//             'Assigned to',
//             l.assigned.isEmpty ? 'Unassigned' : l.assigned,
//             color: l.assigned.isEmpty ? _amber : null,
//           ),
//         ),
//         _Btn(
//           'Assign',
//           Icons.person_add_alt_1_outlined,
//           _cyan,
//           () => _assign(context, l),
//         ),
//       ],
//     ),
//   );

//   Widget _financialCard(_Lead l) => _Card(
//     title: 'Estimate & contract',
//     icon: Icons.request_quote_outlined,
//     trailing: TextButton(
//       onPressed: () => _financials(context, l),
//       child: const Text('Edit'),
//     ),
//     child: Column(
//       children: [
//         _KV('Estimate', l.estimate > 0 ? money(l.estimate) : '—'),
//         _KV('Sent to customer', _sentAmt(l) > 0 ? money(_sentAmt(l)) : '—'),
//         _KV(
//           'Contract value',
//           l.contract > 0 ? money(l.contract) : 'Not set',
//           color: l.contract > 0 ? _cyan : _amber,
//         ),
//         if (_contractNote(l).isNotEmpty)
//           _KV('Contract details', _contractNote(l)),
//         _KV('Verified paid', money(l.paid)),
//         _KV(
//           'Balance due',
//           l.contract > 0 ? money(math.max(0, l.contract - l.paid)) : '—',
//         ),
//       ],
//     ),
//   );

//   // ---------- payment method chooser: Cash or Online (Stripe) ----------
//   Widget _payChooser(_Lead l) => _Card(
//     title: 'How is the customer paying?',
//     icon: Icons.payments_outlined,
//     child: LayoutBuilder(
//       builder: (_, b) {
//         final cash = _payOption(
//           'Pay in cash / offline',
//           'Cash, check or bank transfer received in person',
//           Icons.payments_outlined,
//           _green,
//           () => _paymentScreen(context, s, l, offlineOnly: true),
//         );
//         final online = _payOption(
//           'Pay online (Stripe)',
//           'Card / online checkout - integration coming soon',
//           Icons.credit_card_rounded,
//           _cyan,
//           () => showDialog(
//             context: context,
//             builder: (d) => AlertDialog(
//               backgroundColor: _bgMid,
//               title: const Text(
//                 'Stripe payments',
//                 style: TextStyle(color: Colors.white),
//               ),
//               content: const Text(
//                 'Online payment via Stripe will be connected in the next update. For now, please record the payment as cash / offline.',
//                 style: TextStyle(color: Colors.white70),
//               ),
//               actions: [
//                 TextButton(
//                   onPressed: () => Navigator.pop(d),
//                   child: const Text('OK'),
//                 ),
//               ],
//             ),
//           ),
//           badge: 'Soon',
//         );
//         if (b.maxWidth >= 520) {
//           return Row(
//             crossAxisAlignment: CrossAxisAlignment.stretch,
//             children: [
//               Expanded(child: cash),
//               const SizedBox(width: 12),
//               Expanded(child: online),
//             ],
//           );
//         }
//         return Column(children: [cash, const SizedBox(height: 12), online]);
//       },
//     ),
//   );

//   Widget _payOption(
//     String title,
//     String sub,
//     IconData icon,
//     Color color,
//     VoidCallback onTap, {
//     String? badge,
//   }) => InkWell(
//     borderRadius: BorderRadius.circular(16),
//     onTap: onTap,
//     child: Container(
//       width: double.infinity,
//       padding: const EdgeInsets.all(14),
//       decoration: BoxDecoration(
//         color: color.withOpacity(0.10),
//         borderRadius: BorderRadius.circular(16),
//         border: Border.all(color: color.withOpacity(0.45)),
//       ),
//       child: Row(
//         children: [
//           Icon(icon, color: color, size: 28),
//           const SizedBox(width: 12),
//           Expanded(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(
//                   title,
//                   style: const TextStyle(
//                     color: Colors.white,
//                     fontWeight: FontWeight.w800,
//                     fontSize: 14.5,
//                   ),
//                 ),
//                 const SizedBox(height: 2),
//                 Text(
//                   sub,
//                   style: const TextStyle(color: Colors.white60, fontSize: 12),
//                 ),
//               ],
//             ),
//           ),
//           if (badge != null) ...[
//             const SizedBox(width: 8),
//             _Pill(badge, color),
//           ] else
//             Icon(Icons.chevron_right_rounded, color: color),
//         ],
//       ),
//     ),
//   );

//   Widget _paymentsCard(_Lead l) => _Card(
//     title: 'Customer payments',
//     icon: Icons.account_balance_outlined,
//     child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
//       stream: s.db
//           .collection('leads')
//           .doc(l.id)
//           .collection('payments')
//           .orderBy('date', descending: true)
//           .snapshots(),
//       builder: (_, snap) {
//         final docs = snap.data?.docs ?? [];
//         if (docs.isEmpty) {
//           return const Text(
//             'No payments recorded.',
//             style: TextStyle(color: Colors.white38),
//           );
//         }
//         return Column(
//           children: [
//             for (final p in docs)
//               ListTile(
//                 dense: true,
//                 contentPadding: EdgeInsets.zero,
//                 title: Text(
//                   money(_num(p.data()['amount'])),
//                   style: const TextStyle(
//                     color: Colors.white,
//                     fontWeight: FontWeight.w700,
//                   ),
//                 ),
//                 subtitle: Text(
//                   '${_ts(p.data()['date']) == null ? '' : fmtDate(_ts(p.data()['date'])!)} • ${_payMethods[p.data()['method']] ?? _offlineMethods[p.data()['method']] ?? _onlineMethods[p.data()['method']] ?? p.data()['method'] ?? ''}'
//                   '${(p.data()['note'] ?? '').toString().isEmpty ? '' : ' • ${p.data()['note']}'}',
//                   style: const TextStyle(color: Colors.white54, fontSize: 12),
//                 ),
//                 trailing: p.data()['verified'] == true
//                     ? TextButton(
//                         onPressed: () => _guard(
//                           context,
//                           () => s.setPaymentVerified(
//                             l,
//                             p.id,
//                             _num(p.data()['amount']),
//                             false,
//                           ),
//                           'Updated',
//                         ),
//                         child: const Row(
//                           mainAxisSize: MainAxisSize.min,
//                           children: [
//                             Icon(Icons.verified, color: _green, size: 16),
//                             SizedBox(width: 4),
//                             Text('Verified', style: TextStyle(color: _green)),
//                           ],
//                         ),
//                       )
//                     : FilledButton(
//                         style: FilledButton.styleFrom(
//                           backgroundColor: _amber,
//                           foregroundColor: Colors.black87,
//                           visualDensity: VisualDensity.compact,
//                         ),
//                         onPressed: () => _guard(
//                           context,
//                           () => s.setPaymentVerified(
//                             l,
//                             p.id,
//                             _num(p.data()['amount']),
//                             true,
//                           ),
//                           'Payment verified',
//                         ),
//                         child: const Text('Verify'),
//                       ),
//               ),
//           ],
//         );
//       },
//     ),
//   );

//   Widget _commissionCard(_Lead l) {
//     final cm = s.comOf(l.id);
//     return _Card(
//       title: 'Rep commission',
//       icon: Icons.percent_rounded,
//       trailing: cm == null
//           ? null
//           : TextButton(
//               onPressed: () => _comHistoryDialog(context, cm.id),
//               child: const Text('History'),
//             ),
//       child: cm == null
//           ? Text(
//               'Created automatically when the lead is won with a contract value. Rate: ${_pct(s.repRate(l.repUid))}.',
//               style: const TextStyle(color: Colors.white54, height: 1.4),
//             )
//           : Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 _Pill(_comLabel(cm.status), _comColor(cm.status)),
//                 const SizedBox(height: 8),
//                 _KV('Rate', _pct(cm.rate)),
//                 _KV('Total commission', money(cm.total)),
//                 _KV('Released (verified)', money(cm.rel)),
//                 _KV('Paid out', money(cm.paid)),
//                 if (cm.paidAt != null)
//                   _KV('Last paid', '${fmtDate(cm.paidAt!)} • ${cm.method}'),
//                 const SizedBox(height: 8),
//                 Wrap(
//                   spacing: 8,
//                   runSpacing: 8,
//                   children: [
//                     if (cm.underReview > 0)
//                       _Btn(
//                         'Approve',
//                         Icons.check_rounded,
//                         _green,
//                         () => _approveCom(context, s, cm),
//                         filled: true,
//                       ),
//                     if (cm.ready > 0)
//                       _Btn(
//                         'Mark paid',
//                         Icons.payments_outlined,
//                         _cyan,
//                         () => _payCom(context, s, cm),
//                         filled: true,
//                       ),
//                     _Btn(
//                       'Adjust rate',
//                       Icons.tune_rounded,
//                       _accent,
//                       () => _rateCom(context, s, cm),
//                     ),
//                     _Btn(
//                       cm.status == 'void' ? 'Restore' : 'Void',
//                       Icons.block,
//                       _red,
//                       () => _voidCom(context, s, cm),
//                     ),
//                   ],
//                 ),
//               ],
//             ),
//     );
//   }

//   Widget _historyCard(_Lead l) => _Card(
//     title: 'Full activity history',
//     icon: Icons.history_rounded,
//     child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
//       stream: s.db
//           .collection('leads')
//           .doc(l.id)
//           .collection('history')
//           .orderBy('at', descending: true)
//           .snapshots(),
//       builder: (_, snap) {
//         final docs = snap.data?.docs ?? [];
//         if (docs.isEmpty) {
//           return const Text(
//             'No activity yet.',
//             style: TextStyle(color: Colors.white38),
//           );
//         }
//         return Column(children: [for (final d in docs) _HistoryTile(d.data())]);
//       },
//     ),
//   );

//   // ---------- per-step comments ----------
//   Widget _comments(_Lead l, _StageDef st) {
//     final prefix = '[${st.title}]';
//     return _Card(
//       title: 'Comments & review – ${st.title}',
//       icon: Icons.rate_review_outlined,
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.stretch,
//         children: [
//           Row(
//             crossAxisAlignment: CrossAxisAlignment.end,
//             children: [
//               Expanded(
//                 child: TextField(
//                   controller: _commentCtl,
//                   minLines: 1,
//                   maxLines: 4,
//                   style: const TextStyle(color: Colors.white),
//                   decoration: const InputDecoration(
//                     labelText: 'Add a comment / thought for this step',
//                   ),
//                 ),
//               ),
//               const SizedBox(width: 8),
//               IconButton.filled(
//                 onPressed: () => _sendComment(l, st),
//                 icon: const Icon(Icons.send_rounded, size: 18),
//               ),
//             ],
//           ),
//           const SizedBox(height: 10),
//           StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
//             stream: s.db
//                 .collection('leads')
//                 .doc(l.id)
//                 .collection('history')
//                 .orderBy('at', descending: true)
//                 .snapshots(),
//             builder: (_, snap) {
//               final docs = (snap.data?.docs ?? [])
//                   .where(
//                     (d) => d.data().values.any(
//                       (v) => v.toString().startsWith(prefix),
//                     ),
//                   )
//                   .toList();
//               if (docs.isEmpty) {
//                 return const Text(
//                   'No comments on this step yet.',
//                   style: TextStyle(color: Colors.white38, fontSize: 12.5),
//                 );
//               }
//               return Column(
//                 children: [for (final d in docs) _HistoryTile(d.data())],
//               );
//             },
//           ),
//         ],
//       ),
//     );
//   }

//   // ---------- bottom navigation ----------
//   Widget _bottomBar(
//     _Lead l,
//     _StageDef st,
//     int cur,
//     bool closed,
//     List<_Req> reqs,
//   ) {
//     final last = _stages.length - 1;
//     final isPending = !closed && _view == cur + 1;
//     final reqOk = reqs.every((r) => r.ok);
//     return SafeArea(
//       top: false,
//       child: Container(
//         padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
//         decoration: BoxDecoration(
//           color: Colors.black.withOpacity(0.25),
//           border: const Border(top: BorderSide(color: Colors.white12)),
//         ),
//         child: Center(
//           child: ConstrainedBox(
//             constraints: const BoxConstraints(maxWidth: 860),
//             child: LayoutBuilder(
//               builder: (_, b) {
//                 final narrow = b.maxWidth < 520;
//                 Widget? primary;
//                 if (isPending && !reqOk) {
//                   primary = FilledButton.icon(
//                     onPressed: () => _fill(l, st),
//                     icon: const Icon(Icons.edit_note, size: 18),
//                     label: const Text('Fill required details'),
//                   );
//                 } else if (isPending) {
//                   primary = FilledButton.icon(
//                     onPressed: () => _continueFrom(l, st, _view),
//                     icon: const Icon(Icons.lock_open_rounded, size: 18),
//                     label: Text(
//                       narrow
//                           ? 'Mark done & continue'
//                           : 'Mark "${st.title}" & continue',
//                       overflow: TextOverflow.ellipsis,
//                     ),
//                   );
//                 } else if (_view < last && (closed || _view + 1 <= cur + 1)) {
//                   primary = FilledButton.icon(
//                     onPressed: () => _goTo(_view + 1),
//                     icon: const Icon(Icons.arrow_forward_rounded, size: 18),
//                     label: const Text('Next'),
//                   );
//                 }
//                 final back = _view > 0
//                     ? OutlinedButton.icon(
//                         onPressed: () => _goTo(_view - 1),
//                         icon: const Icon(Icons.arrow_back_rounded, size: 18),
//                         label: const Text('Back'),
//                       )
//                     : null;
//                 return Row(
//                   children: [
//                     if (back != null) back,
//                     if (back != null && primary != null && narrow)
//                       const SizedBox(width: 10),
//                     if (narrow && primary != null)
//                       Expanded(child: primary)
//                     else ...[
//                       const Spacer(),
//                       if (primary != null) primary,
//                     ],
//                   ],
//                 );
//               },
//             ),
//           ),
//         ),
//       ),
//     );
//   }
// }
