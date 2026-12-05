part of '../admin_sales_dashboard.dart';

// =========================================================
// 1 · LEADS
// =========================================================
List<List<dynamic>> _leadRows(_Store s, Iterable<_Lead> list) => [
  [
    'Lead ID',
    'Submitted',
    'Rep ID',
    'Rep',
    'Customer',
    'Phone',
    'Email',
    'Address',
    'Service',
    'Budget min',
    'Budget max',
    'Status',
    'Assigned to',
    'Estimate',
    'Contract value',
    'Customer paid (verified)',
    'Last updated',
  ],
  for (final l in list)
    [
      l.id,
      fmtDate(l.created),
      l.repId,
      s.repLabel(l.repUid, l.repName),
      l.customer,
      l.phone,
      l.email,
      l.address,
      l.service,
      l.budgetMin,
      l.budgetMax,
      LeadStatus.label(l.status),
      l.assigned,
      l.estimate,
      l.contract,
      l.paid,
      fmtDate(l.updated),
    ],
];

class _LeadsPage extends StatefulWidget {
  const _LeadsPage(this.s);
  final _Store s;
  @override
  State<_LeadsPage> createState() => _LeadsPageState();
}

class _LeadsPageState extends State<_LeadsPage> {
  String _q = '', _status = 'all', _rep = 'all', _assigned = 'all';
  int _limit = 40;

  List<_Lead> get _filtered {
    final q = _q.toLowerCase();
    return widget.s.leads.where((l) {
      if (_status == 'open' && !LeadStatus.isOpen(l.status)) return false;
      if (_status != 'all' && _status != 'open' && l.status != _status)
        return false;
      if (_rep != 'all' && l.repUid != _rep) return false;
      if (_assigned == 'none' && l.assigned.isNotEmpty) return false;
      if (_assigned != 'all' && _assigned != 'none' && l.assigned != _assigned)
        return false;
      if (q.isEmpty) return true;
      return l.customer.toLowerCase().contains(q) ||
          l.phone.contains(q) ||
          l.address.toLowerCase().contains(q) ||
          l.service.toLowerCase().contains(q) ||
          l.repName.toLowerCase().contains(q) ||
          l.repId.toLowerCase().contains(q);
    }).toList();
  }

  Widget _dd(
    String label,
    String value,
    Map<String, String> opts,
    ValueChanged<String> on,
  ) => DropdownButtonFormField<String>(
    value: opts.containsKey(value) ? value : opts.keys.first,
    isExpanded: true,
    dropdownColor: _bgMid,
    style: _white,
    iconEnabledColor: Colors.white70,
    decoration: _deco(label),
    items: [
      for (final e in opts.entries)
        DropdownMenuItem(
          value: e.key,
          child: Text(e.value, overflow: TextOverflow.ellipsis),
        ),
    ],
    onChanged: (v) => setState(() {
      on(v ?? 'all');
      _limit = 40;
    }),
  );

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    final list = _filtered;
    final shown = list.take(_limit).toList();
    final statusOpts = {
      'all': 'All statuses',
      'open': 'All open',
      for (final st in [
        ...LeadStatus.flow,
        LeadStatus.lost,
        LeadStatus.rejected,
      ])
        st: LeadStatus.label(st),
    };
    final repOpts = {
      'all': 'All reps',
      for (final r in s.reps.where(
        (r) => r.status == 'approved' || r.status == 'suspended',
      ))
        r.uid: r.name,
    };
    final asnOpts = {
      'all': 'Anyone',
      'none': 'Unassigned',
      for (final e in s.estimators) e: e,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Card(
          child: Column(
            children: [
              TextField(
                style: _white,
                cursorColor: Colors.white,
                onChanged: (v) => setState(() {
                  _q = v.trim();
                  _limit = 40;
                }),
                decoration: _deco(
                  'Search customer, phone, address, service, rep',
                  icon: Icons.search,
                ),
              ),
              const SizedBox(height: 12),
              _Grid([
                _dd('Status', _status, statusOpts, (v) => _status = v),
                _dd('Representative', _rep, repOpts, (v) => _rep = v),
                _dd('Assigned to', _assigned, asnOpts, (v) => _assigned = v),
              ], minW: 220),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${list.length} lead${list.length == 1 ? '' : 's'}',
                      style: const TextStyle(color: Colors.white60),
                    ),
                  ),
                  _Btn(
                    'Export CSV',
                    Icons.download_rounded,
                    _accent,
                    list.isEmpty
                        ? null
                        : () => _export(
                            context,
                            'leads_${_iso(DateTime.now())}',
                            _leadRows(s, list),
                          ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (list.isEmpty)
          const _Card(
            child: _Empty(Icons.search_off, 'No leads match these filters.'),
          )
        else ...[
          LayoutBuilder(
            builder: (_, b) {
              final wide = b.maxWidth >= 900;
              return Column(
                children: [
                  if (wide)
                    const Padding(
                      padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
                      child: Row(
                        children: [
                          Expanded(flex: 3, child: _H('Customer')),
                          Expanded(flex: 2, child: _H('Service')),
                          Expanded(flex: 2, child: _H('Rep')),
                          Expanded(flex: 2, child: _H('Status')),
                          Expanded(flex: 2, child: _H('Assigned')),
                          Expanded(flex: 2, child: _H('Contract')),
                          Expanded(flex: 2, child: _H('Submitted')),
                        ],
                      ),
                    ),
                  for (final l in shown) _LeadRow(s, l, wide),
                ],
              );
            },
          ),
          if (list.length > shown.length)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Center(
                child: TextButton(
                  onPressed: () => setState(() => _limit += 40),
                  child: Text('Show more (${list.length - shown.length} left)'),
                ),
              ),
            ),
        ],
      ],
    );
  }
}

class _H extends StatelessWidget {
  const _H(this.t);
  final String t;
  @override
  Widget build(BuildContext context) => Text(
    t.toUpperCase(),
    style: const TextStyle(
      color: Colors.white38,
      fontSize: 11,
      letterSpacing: 0.8,
      fontWeight: FontWeight.w700,
    ),
  );
}

class _LeadRow extends StatelessWidget {
  const _LeadRow(this.s, this.l, this.wide);
  final _Store s;
  final _Lead l;
  final bool wide;
  @override
  Widget build(BuildContext context) {
    final status = _Pill(
      LeadStatus.label(l.status),
      LeadStatus.color(l.status),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _openLead(context, s, l.id),
        child: _Card(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: wide
              ? Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l.customer,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            l.phone,
                            style: const TextStyle(
                              color: Colors.white54,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(
                        l.service,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(
                        s.repLabel(l.repUid, l.repName),
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: status,
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(
                        l.assigned.isEmpty ? '—' : l.assigned,
                        style: TextStyle(
                          color: l.assigned.isEmpty ? _amber : Colors.white70,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(
                        l.contract > 0
                            ? money(l.contract, cents: false)
                            : l.budget,
                        style: const TextStyle(color: _cyan, fontSize: 13),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(
                        fmtDate(l.created),
                        style: const TextStyle(
                          color: Colors.white54,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l.customer,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 15.5,
                            ),
                          ),
                        ),
                        status,
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${l.service}  •  ${l.contract > 0 ? money(l.contract, cents: false) : l.budget}',
                      style: const TextStyle(
                        color: Colors.white60,
                        fontSize: 13,
                      ),
                    ),
                    Text(
                      '${s.repLabel(l.repUid, l.repName)}  •  ${l.assigned.isEmpty ? 'Unassigned' : l.assigned}  •  ${timeAgo(l.created)}',
                      style: const TextStyle(
                        color: Colors.white38,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
