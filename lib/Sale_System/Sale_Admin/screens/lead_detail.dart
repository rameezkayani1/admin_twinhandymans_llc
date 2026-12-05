part of '../admin_sales_dashboard.dart';

// =========================================================
// STAGE-BY-STAGE PIPELINE (one step done -> next unlocks)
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
    'Lead received from the rep',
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
    'Quote has been shared with the customer',
    Icons.send_outlined,
  ),
  _StageDef(
    'won',
    'Contract approved',
    'Customer approved - contract value recorded',
    Icons.handshake_outlined,
  ),
  _StageDef(
    'in_progress',
    'Work in progress',
    'Job has started on site',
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
    'Collect payment - online or offline',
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

// Label / colour that work even if LeadStatus doesn't know the new keys yet.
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

/// Returns an error message if the lead may NOT move into [target], else null.
Future<String?> _gate(_Store s, _Lead l, _StageDef target) async {
  switch (target.key) {
    case 'won':
      if (l.contract <= 0) return 'Record the approved contract value first.';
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
// TRACKER WIDGET
// ---------------------------------------------------------
class _StageTracker extends StatelessWidget {
  const _StageTracker(
    this.s,
    this.l, {
    required this.onFinancials,
    required this.onPayment,
  });
  final _Store s;
  final _Lead l;
  final VoidCallback onFinancials, onPayment;

  @override
  Widget build(BuildContext context) {
    final cur = _stageIndex(l.status);
    final closed = cur < 0; // lost / rejected / legacy status
    final double done = closed ? 0.0 : (cur + 1) / _stages.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: done,
                  minHeight: 8,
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
        const SizedBox(height: 14),
        if (closed)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _red.withOpacity(0.12),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _red.withOpacity(0.4)),
            ),
            child: Text(
              'This lead is ${_statusLabel(l.status)}. ${l.s('lostReason')}',
              style: const TextStyle(color: Colors.white70),
            ),
          )
        else
          for (var i = 0; i < _stages.length; i++) _tile(context, i, cur),
        if (!closed && cur < _stages.length - 1) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              if (cur > 0)
                TextButton.icon(
                  onPressed: () => _stepBack(context, s, l),
                  icon: const Icon(Icons.undo_rounded, size: 16),
                  label: const Text('Undo last step'),
                ),
              const Spacer(),
              TextButton.icon(
                onPressed: () => _closeLead(context, s, l),
                style: TextButton.styleFrom(foregroundColor: _red),
                icon: const Icon(Icons.cancel_outlined, size: 16),
                label: const Text('Close as lost / rejected'),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _tile(BuildContext c, int i, int cur) {
    final st = _stages[i];
    final isDone = i <= cur;
    final isNext = i == cur + 1;
    final isLast = i == _stages.length - 1;
    final color = isDone ? _green : (isNext ? _accent : Colors.white24);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 36,
            child: Column(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isDone
                        ? _green
                        : (isNext ? _accent.withOpacity(0.2) : Colors.white10),
                    border: Border.all(color: color, width: 2),
                  ),
                  child: Icon(
                    isDone
                        ? Icons.check_rounded
                        : (isNext ? st.icon : Icons.lock_outline_rounded),
                    size: 16,
                    color: isDone ? Colors.black87 : color,
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: i < cur ? _green : Colors.white12,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                padding: isNext
                    ? const EdgeInsets.all(12)
                    : const EdgeInsets.symmetric(vertical: 4),
                decoration: isNext
                    ? BoxDecoration(
                        color: _accent.withOpacity(0.10),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: _accent.withOpacity(0.45)),
                      )
                    : null,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      st.title,
                      style: TextStyle(
                        color: (isDone || isNext)
                            ? Colors.white
                            : Colors.white38,
                        fontWeight: FontWeight.w700,
                        fontSize: 14.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isNext ? st.hint : (isDone ? 'Done' : 'Locked'),
                      style: TextStyle(
                        color: isNext ? Colors.white60 : Colors.white30,
                        fontSize: 12,
                      ),
                    ),
                    if (isNext) ...[
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (st.key == 'won')
                            _Btn(
                              'Set contract value',
                              Icons.request_quote_outlined,
                              _cyan,
                              onFinancials,
                            ),
                          if (st.key == 'payment_pending' ||
                              st.key == 'payment_review')
                            _Btn(
                              'Record payment',
                              Icons.add_card_rounded,
                              _green,
                              onPayment,
                            ),
                          _Btn(
                            'Mark "${st.title}"',
                            Icons.lock_open_rounded,
                            _accent,
                            () => _advanceStage(c, s, l, st),
                            filled: true,
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------
// PAYMENT SCREEN (Online / Offline)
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

Future<void> _paymentScreen(BuildContext c, _Store s, _Lead l) async {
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
                  const Text(
                    'Record customer payment',
                    style: TextStyle(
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
                  DropdownButtonFormField<String>(
                    value: method,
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
// LEAD DETAIL (dialog, full-screen-ish on phones)
// =========================================================
void _openLead(BuildContext c, _Store s, String id) {
  final size = MediaQuery.of(c).size;
  showDialog(
    context: c,
    builder: (_) => Dialog(
      backgroundColor: _bgMid,
      insetPadding: EdgeInsets.all(size.width < 700 ? 8 : 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: Colors.white.withOpacity(0.12)),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 1040,
          maxHeight: size.height * 0.93,
        ),
        child: _LeadDetail(s, id),
      ),
    ),
  );
}

class _LeadDetail extends StatelessWidget {
  const _LeadDetail(this.s, this.id);
  final _Store s;
  final String id;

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

  Future<void> _addPayment(BuildContext c, _Lead l) => _paymentScreen(c, s, l);

  Future<void> _note(BuildContext c, _Lead l) async {
    final r = await _form(c, 'Add internal note', [
      const _F('note', 'Note', lines: 3),
    ]);
    if (r == null || !c.mounted) return;
    await _guard(c, () => s.addNote(l, r['note']!), 'Note added');
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: s,
    builder: (context, _) {
      final l = s.lead(id);
      if (l == null) {
        return const SizedBox(
          height: 200,
          child: _Empty(Icons.search_off, 'Lead not found.'),
        );
      }
      final cm = s.comOf(l.id);

      final info = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Card(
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
          ),
          const SizedBox(height: 12),
          _Card(
            title: 'Job',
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
                      style: const TextStyle(
                        color: Colors.white70,
                        height: 1.4,
                      ),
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
          ),
          if (l.photos.isNotEmpty) ...[
            const SizedBox(height: 12),
            _Card(
              title: 'Photos (${l.photos.length})',
              icon: Icons.photo_library_outlined,
              child: SizedBox(
                height: 100,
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
                              width: 130,
                              height: 100,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          _Card(
            title: 'Activity history',
            icon: Icons.history_rounded,
            trailing: TextButton.icon(
              onPressed: () => _note(context, l),
              icon: const Icon(Icons.note_add_outlined, size: 16),
              label: const Text('Add note'),
            ),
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
                return Column(
                  children: [for (final d in docs) _HistoryTile(d.data())],
                );
              },
            ),
          ),
        ],
      );

      final manage = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Card(
            title: 'Progress',
            icon: Icons.flag_outlined,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _StageTracker(
                  s,
                  l,
                  onFinancials: () => _financials(context, l),
                  onPayment: () => _addPayment(context, l),
                ),
                const Divider(color: Colors.white12, height: 24),
                _KV(
                  'Assigned to',
                  l.assigned.isEmpty ? 'Unassigned' : l.assigned,
                  color: l.assigned.isEmpty ? _amber : null,
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: _Btn(
                    'Assign',
                    Icons.person_add_alt_1_outlined,
                    _cyan,
                    () => _assign(context, l),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _Card(
            title: 'Estimate & contract',
            icon: Icons.request_quote_outlined,
            trailing: TextButton(
              onPressed: () => _financials(context, l),
              child: const Text('Edit'),
            ),
            child: Column(
              children: [
                _KV('Estimate', l.estimate > 0 ? money(l.estimate) : '—'),
                _KV(
                  'Contract value',
                  l.contract > 0 ? money(l.contract) : 'Not set',
                  color: l.contract > 0 ? _cyan : _amber,
                ),
                _KV('Verified paid', money(l.paid)),
                _KV(
                  'Balance due',
                  l.contract > 0
                      ? money(math.max(0, l.contract - l.paid))
                      : '—',
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _Card(
            title: 'Customer payments',
            icon: Icons.account_balance_outlined,
            trailing: TextButton.icon(
              onPressed: () => _addPayment(context, l),
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Add'),
            ),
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
                          style: const TextStyle(
                            color: Colors.white54,
                            fontSize: 12,
                          ),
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
                                    Icon(
                                      Icons.verified,
                                      color: _green,
                                      size: 16,
                                    ),
                                    SizedBox(width: 4),
                                    Text(
                                      'Verified',
                                      style: TextStyle(color: _green),
                                    ),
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
          ),
          const SizedBox(height: 12),
          _Card(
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
                        _KV(
                          'Last paid',
                          '${fmtDate(cm.paidAt!)} • ${cm.method}',
                        ),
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
          ),
        ],
      );

      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 8, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    l.customer,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                _Pill(_statusLabel(l.status), _statusColor(l.status)),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close, color: Colors.white70),
                ),
              ],
            ),
          ),
          const Divider(color: Colors.white12, height: 1),
          Expanded(
            child: LayoutBuilder(
              builder: (_, b) {
                final two = b.maxWidth >= 760;
                return SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: two
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: info),
                            const SizedBox(width: 14),
                            Expanded(child: manage),
                          ],
                        )
                      : Column(
                          children: [manage, const SizedBox(height: 12), info],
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
