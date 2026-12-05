part of '../admin_sales_dashboard.dart';

// =========================================================
// COMMISSION ACTIONS (shared by lead detail + commissions page)
// =========================================================
Future<void> _approveCom(BuildContext c, _Store s, _Com m) async {
  final ok = await _confirm(
    c,
    'Approve commission',
    'Approve ${money(m.rel - m.paid)} for payout? It is based on customer payments you have verified.',
    color: _green,
    ok: 'Approve',
  );
  if (ok && c.mounted)
    await _guard(c, () => s.approveCom(m), 'Commission approved');
}

Future<void> _payCom(BuildContext c, _Store s, _Com m) async {
  if (m.ready <= 0) {
    _toast(
      c,
      'Nothing approved and unpaid. Approve the commission first.',
      error: true,
    );
    return;
  }
  final r = await _form(
    c,
    'Mark commission as paid',
    [
      _F(
        'amount',
        'Amount paid',
        initial: m.ready.toStringAsFixed(2),
        number: true,
      ),
      _F('date', 'Payment date', initial: _iso(DateTime.now()), date: true),
      const _F(
        'method',
        'Payment method',
        options: _payMethods,
        initial: 'zelle',
      ),
      const _F('ref', 'Reference / note (optional)', required: false),
    ],
    message: 'Up to ${money(m.ready)} is approved and unpaid.',
    confirm: 'Record payment',
    color: _green,
  );
  if (r == null || !c.mounted) return;
  final amount = double.parse(r['amount']!);
  if (amount <= 0 || amount > m.ready + 0.005) {
    _toast(
      c,
      'Amount must be between \$0.01 and ${money(m.ready)}',
      error: true,
    );
    return;
  }
  await _guard(
    c,
    () => s.payCom(
      m,
      amount,
      DateTime.parse(r['date']!),
      r['method']!,
      r['ref'] ?? '',
    ),
    'Payment recorded',
  );
}

Future<void> _rateCom(BuildContext c, _Store s, _Com m) async {
  final r = await _form(
    c,
    'Adjust commission rate',
    [
      _F(
        'rate',
        'Rate',
        initial: (m.rate * 100).toString().replaceAll(RegExp(r'\.0$'), ''),
        number: true,
        suffix: '%',
      ),
      const _F('reason', 'Reason (kept in history)', required: false, lines: 2),
    ],
    message:
        'Changes this commission only. Change a rep\'s default in Representatives.',
  );
  if (r == null || !c.mounted) return;
  final rate = double.parse(r['rate']!);
  if (rate > 100) {
    _toast(c, 'Rate must be 0–100', error: true);
    return;
  }
  await _guard(
    c,
    () => s.setComRate(m, rate / 100, r['reason'] ?? ''),
    'Rate updated',
  );
}

Future<void> _voidCom(BuildContext c, _Store s, _Com m) async {
  final r = await _form(
    c,
    m.status == 'void' ? 'Restore commission' : 'Void commission',
    [const _F('reason', 'Reason', required: false, lines: 2)],
    confirm: m.status == 'void' ? 'Restore' : 'Void',
    color: m.status == 'void' ? _green : _red,
  );
  if (r == null || !c.mounted) return;
  await _guard(
    c,
    () => s.voidCom(m, m.status != 'void', r['reason'] ?? ''),
    'Updated',
  );
}

void _comHistoryDialog(BuildContext c, String id) {
  showDialog(
    context: c,
    builder: (ctx) => AlertDialog(
      backgroundColor: _bgMid,
      title: const Text(
        'Commission history',
        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
      ),
      content: SizedBox(
        width: 420,
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('commissions')
              .doc(id)
              .collection('history')
              .orderBy('at', descending: true)
              .snapshots(),
          builder: (_, snap) {
            final docs = snap.data?.docs ?? [];
            if (docs.isEmpty) {
              return const Text(
                'No entries yet.',
                style: TextStyle(color: Colors.white60),
              );
            }
            return ListView(
              shrinkWrap: true,
              children: [for (final d in docs) _HistoryTile(d.data())],
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Close'),
        ),
      ],
    ),
  );
}
