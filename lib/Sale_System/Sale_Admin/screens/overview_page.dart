part of '../admin_sales_dashboard.dart';

// =========================================================
// 0 · OVERVIEW
// =========================================================
class _OverviewPage extends StatelessWidget {
  const _OverviewPage(this.s, this.go);
  final _Store s;
  final ValueChanged<int> go;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final leads = s.leads;
    final won = leads.where((l) => LeadStatus.isWon(l.status)).toList();
    final open = leads.where((l) => LeadStatus.isOpen(l.status)).length;
    final wonValue = won.fold(0.0, (a, l) => a + l.contract);
    final collected = leads.fold(0.0, (a, l) => a + l.paid);
    final review = s.coms.fold(0.0, (a, c) => a + c.underReview);
    final ready = s.coms.fold(0.0, (a, c) => a + c.ready);
    final paidOut = s.coms.fold(0.0, (a, c) => a + c.paid);
    final todayN = leads
        .where(
          (l) =>
              l.created.year == now.year &&
              l.created.month == now.month &&
              l.created.day == now.day,
        )
        .length;

    final months = List.generate(
      6,
      (i) => DateTime(now.year, now.month - 5 + i, 1),
    );
    final subm = <double>[], wn = <double>[];
    for (final m in months) {
      final inM = leads.where(
        (l) => l.created.year == m.year && l.created.month == m.month,
      );
      subm.add(inM.length.toDouble());
      wn.add(inM.where((l) => LeadStatus.isWon(l.status)).length.toDouble());
    }

    final byRep = <String, List<double>>{}; // uid -> [leads, won, value]
    for (final l in leads.where((l) => l.created.year == now.year)) {
      final r = byRep.putIfAbsent(l.repUid, () => [0, 0, 0]);
      r[0]++;
      if (LeadStatus.isWon(l.status)) {
        r[1]++;
        r[2] += l.contract;
      }
    }
    final top = byRep.entries.toList()
      ..sort((a, b) => b.value[2].compareTo(a.value[2]));
    final fresh = leads
        .where((l) => l.status == LeadStatus.submitted)
        .take(6)
        .toList();
    final toApprove = s.coms.where((c) => c.underReview > 0).take(5).toList();
    final stages = [
      for (final st in LeadStatus.flow)
        MapEntry(st, leads.where((l) => l.status == st).length),
    ];
    final maxStage = stages.fold<int>(1, (a, e) => math.max(a, e.value));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Grid([
          _Kpi(
            'New leads today',
            '$todayN',
            Icons.bolt_rounded,
            _amber,
            sub:
                '${leads.where((l) => l.status == LeadStatus.submitted).length} awaiting first contact',
            onTap: () => go(1),
          ),
          _Kpi(
            'Total leads',
            '${leads.length}',
            Icons.assignment_outlined,
            _accent,
            sub: '$open open',
          ),
          _Kpi(
            'Jobs won',
            '${won.length}',
            Icons.emoji_events_outlined,
            _cyan,
            sub:
                '${leads.isEmpty ? 0 : (won.length / leads.length * 100).round()}% conversion',
          ),
          _Kpi(
            'Won contract value',
            money(wonValue, cents: false),
            Icons.handshake_outlined,
            _green,
          ),
          _Kpi(
            'Customer payments (verified)',
            money(collected, cents: false),
            Icons.account_balance_outlined,
            _cyan,
          ),
          _Kpi(
            'Commissions to approve',
            money(review),
            Icons.fact_check_outlined,
            _amber,
            onTap: () => go(2),
          ),
          _Kpi(
            'Approved, unpaid',
            money(ready),
            Icons.account_balance_wallet_outlined,
            _orange,
            onTap: () => go(2),
          ),
          _Kpi(
            'Commissions paid',
            money(paidOut),
            Icons.savings_outlined,
            _green,
          ),
        ]),
        LayoutBuilder(
          builder: (_, b) {
            final two = b.maxWidth >= 860;
            final attention = _Card(
              title: 'Needs attention',
              icon: Icons.notifications_active_outlined,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'New leads to contact',
                    style: TextStyle(color: Colors.white60, fontSize: 12.5),
                  ),
                  const SizedBox(height: 6),
                  if (fresh.isEmpty)
                    const Text(
                      'Nothing waiting. Nice.',
                      style: TextStyle(color: Colors.white38),
                    )
                  else
                    for (final l in fresh)
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(l.customer, style: _white),
                        subtitle: Text(
                          '${l.service} • ${l.repName} • ${timeAgo(l.created)}',
                          style: const TextStyle(
                            color: Colors.white54,
                            fontSize: 12,
                          ),
                        ),
                        trailing: const Icon(
                          Icons.chevron_right,
                          color: Colors.white38,
                        ),
                        onTap: () => _openLead(context, s, l.id),
                      ),
                  const Divider(color: Colors.white12, height: 24),
                  const Text(
                    'Commissions awaiting approval',
                    style: TextStyle(color: Colors.white60, fontSize: 12.5),
                  ),
                  const SizedBox(height: 6),
                  if (toApprove.isEmpty)
                    const Text('None.', style: TextStyle(color: Colors.white38))
                  else
                    for (final c in toApprove)
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          '${s.repLabel(c.repUid, 'Rep')} · ${c.customer}',
                          style: _white,
                        ),
                        subtitle: Text(
                          money(c.underReview),
                          style: const TextStyle(color: _amber, fontSize: 12.5),
                        ),
                        trailing: TextButton(
                          onPressed: () => _approveCom(context, s, c),
                          child: const Text('Approve'),
                        ),
                      ),
                ],
              ),
            );
            final trend = _Card(
              title: 'Last 6 months',
              icon: Icons.show_chart_rounded,
              child: Column(
                children: [
                  _MonthBars([for (final m in months) monthName(m)], subm, wn),
                  const SizedBox(height: 10),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _Dot(_accent, 'Leads submitted'),
                      SizedBox(width: 16),
                      _Dot(_green, 'Won'),
                    ],
                  ),
                ],
              ),
            );
            return Padding(
              padding: const EdgeInsets.only(top: 16),
              child: two
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: attention),
                        const SizedBox(width: 12),
                        Expanded(child: trend),
                      ],
                    )
                  : Column(
                      children: [attention, const SizedBox(height: 12), trend],
                    ),
            );
          },
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (_, b) {
            final two = b.maxWidth >= 860;
            final pipe = _Card(
              title: 'Pipeline',
              icon: Icons.filter_alt_outlined,
              child: Column(
                children: [
                  for (final e in stages)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 120,
                            child: Text(
                              LeadStatus.label(e.key),
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: e.value / maxStage,
                                minHeight: 10,
                                backgroundColor: Colors.white10,
                                color: LeadStatus.color(e.key),
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 34,
                            child: Text(
                              '${e.value}',
                              textAlign: TextAlign.right,
                              style: _white,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            );
            final reps = _Card(
              title: 'Top representatives · ${now.year}',
              icon: Icons.military_tech_outlined,
              trailing: TextButton(
                onPressed: () => go(4),
                child: const Text('Full report'),
              ),
              child: top.isEmpty
                  ? const Text(
                      'No data yet.',
                      style: TextStyle(color: Colors.white38),
                    )
                  : Column(
                      children: [
                        for (var i = 0; i < math.min(5, top.length); i++)
                          ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: CircleAvatar(
                              radius: 14,
                              backgroundColor: _accent.withOpacity(0.25),
                              child: Text(
                                '${i + 1}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            title: Text(
                              s.repLabel(top[i].key, 'Unknown rep'),
                              style: _white,
                            ),
                            subtitle: Text(
                              '${top[i].value[0].toInt()} leads • ${top[i].value[1].toInt()} won',
                              style: const TextStyle(
                                color: Colors.white54,
                                fontSize: 12,
                              ),
                            ),
                            trailing: Text(
                              money(top[i].value[2], cents: false),
                              style: const TextStyle(
                                color: _green,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                      ],
                    ),
            );
            return two
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: pipe),
                      const SizedBox(width: 12),
                      Expanded(child: reps),
                    ],
                  )
                : Column(children: [pipe, const SizedBox(height: 12), reps]);
          },
        ),
      ],
    );
  }
}
