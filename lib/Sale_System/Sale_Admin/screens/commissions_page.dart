part of '../admin_sales_dashboard.dart';

// =========================================================
// 2 · COMMISSIONS
// =========================================================
class _CommissionsPage extends StatefulWidget {
  const _CommissionsPage(this.s);
  final _Store s;
  @override
  State<_CommissionsPage> createState() => _CommissionsPageState();
}

class _CommissionsPageState extends State<_CommissionsPage> {
  String _f = 'all';
  String _rep = 'all';

  static const _filters = {
    'all': 'All',
    'pending': 'Awaiting customer',
    'payable': 'Needs approval',
    'approved': 'Approved',
    'partially_paid': 'Partially paid',
    'paid': 'Paid',
    'void': 'Void',
  };

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    final all = s.coms.where((c) => _rep == 'all' || c.repUid == _rep).toList();
    final list = all.where((c) => _f == 'all' || c.status == _f).toList();
    final active = all.where((c) => c.status != 'void');
    final awaiting = active.fold(0.0, (a, c) => a + c.awaiting);
    final review = active.fold(0.0, (a, c) => a + c.underReview);
    final ready = active.fold(0.0, (a, c) => a + c.ready);
    final paid = active.fold(0.0, (a, c) => a + c.paid);
    final outstanding = active.fold(0.0, (a, c) => a + c.outstanding);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Grid([
          _Kpi(
            'Awaiting customer payment',
            money(awaiting),
            Icons.hourglass_top_rounded,
            Colors.white70,
          ),
          _Kpi(
            'Needs your approval',
            money(review),
            Icons.fact_check_outlined,
            _amber,
          ),
          _Kpi(
            'Approved – ready to pay',
            money(ready),
            Icons.account_balance_wallet_outlined,
            _cyan,
          ),
          _Kpi(
            'Paid out',
            money(paid),
            Icons.savings_outlined,
            _green,
            sub: 'Outstanding ${money(outstanding)}',
          ),
        ]),
        const SizedBox(height: 12),
        _Card(
          child: Column(
            children: [
              DropdownButtonFormField<String>(
                value: _rep,
                isExpanded: true,
                dropdownColor: _bgMid,
                style: _white,
                iconEnabledColor: Colors.white70,
                decoration: _deco('Representative'),
                items: [
                  const DropdownMenuItem(value: 'all', child: Text('All reps')),
                  for (final r in s.reps)
                    DropdownMenuItem(value: r.uid, child: Text(r.name)),
                ],
                onChanged: (v) => setState(() => _rep = v ?? 'all'),
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final e in _filters.entries)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(e.value),
                          selected: _f == e.key,
                          onSelected: (_) => setState(() => _f = e.key),
                          selectedColor: _accent,
                          backgroundColor: Colors.white.withOpacity(0.08),
                          labelStyle: const TextStyle(color: Colors.white),
                          side: BorderSide(
                            color: Colors.white.withOpacity(0.15),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${list.length} commission${list.length == 1 ? '' : 's'}',
                      style: const TextStyle(color: Colors.white60),
                    ),
                  ),
                  _Btn(
                    'Export CSV',
                    Icons.download_rounded,
                    _accent,
                    list.isEmpty
                        ? null
                        : () {
                            _export(
                              context,
                              'commissions_${_iso(DateTime.now())}',
                              [
                                [
                                  'Lead ID',
                                  'Rep',
                                  'Customer',
                                  'Service',
                                  'Contract value',
                                  'Rate',
                                  'Total commission',
                                  'Released',
                                  'Paid out',
                                  'Outstanding',
                                  'Status',
                                  'Last paid',
                                  'Method',
                                ],
                                for (final c in list)
                                  [
                                    c.id,
                                    s.repLabel(c.repUid, ''),
                                    c.customer,
                                    c.service,
                                    c.cv,
                                    _pct(c.rate),
                                    c.total,
                                    c.rel,
                                    c.paid,
                                    c.outstanding,
                                    _comLabel(c.status),
                                    c.paidAt == null ? '' : fmtDate(c.paidAt!),
                                    c.method,
                                  ],
                              ],
                            );
                          },
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (list.isEmpty)
          const _Card(
            child: _Empty(
              Icons.payments_outlined,
              'No commissions here yet. They appear automatically when a lead is won with a contract value.',
            ),
          )
        else
          _Grid([for (final c in list) _ComCard(s, c)], minW: 380),
      ],
    );
  }
}

class _ComCard extends StatelessWidget {
  const _ComCard(this.s, this.c);
  final _Store s;
  final _Com c;
  @override
  Widget build(BuildContext context) => _Card(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.repLabel(c.repUid, 'Rep'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 15.5,
                    ),
                  ),
                  Text(
                    '${c.customer} • ${c.service}',
                    style: const TextStyle(
                      color: Colors.white54,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ),
            _Pill(_comLabel(c.status), _comColor(c.status)),
          ],
        ),
        const Divider(color: Colors.white12, height: 22),
        _KV('Contract value', money(c.cv)),
        _KV('Rate', _pct(c.rate)),
        _KV('Total commission', money(c.total)),
        _KV('Released (verified)', money(c.rel)),
        _KV('Paid out', money(c.paid)),
        if (c.paidAt != null)
          _KV('Last paid', '${fmtDate(c.paidAt!)} • ${c.method}'),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (c.underReview > 0)
              _Btn(
                'Approve',
                Icons.check_rounded,
                _green,
                () => _approveCom(context, s, c),
                filled: true,
              ),
            if (c.ready > 0)
              _Btn(
                'Mark paid',
                Icons.payments_outlined,
                _cyan,
                () => _payCom(context, s, c),
                filled: true,
              ),
            _Btn(
              'Rate',
              Icons.tune_rounded,
              _accent,
              () => _rateCom(context, s, c),
            ),
            _Btn(
              'History',
              Icons.history_rounded,
              Colors.white70,
              () => _comHistoryDialog(context, c.id),
            ),
            _Btn(
              'Lead',
              Icons.open_in_new_rounded,
              Colors.white70,
              () => _openLead(context, s, c.id),
            ),
            _Btn(
              c.status == 'void' ? 'Restore' : 'Void',
              Icons.block,
              _red,
              () => _voidCom(context, s, c),
            ),
          ],
        ),
      ],
    ),
  );
}
