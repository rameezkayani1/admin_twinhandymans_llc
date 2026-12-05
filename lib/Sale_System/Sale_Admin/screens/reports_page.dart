part of '../admin_sales_dashboard.dart';

// =========================================================
// 4 · REPORTS
// =========================================================
class _ReportsPage extends StatefulWidget {
  const _ReportsPage(this.s);
  final _Store s;
  @override
  State<_ReportsPage> createState() => _ReportsPageState();
}

class _Agg {
  int leads = 0, won = 0, completed = 0, lost = 0;
  double value = 0, collected = 0, commission = 0, commissionPaid = 0;
  double get conv => leads == 0 ? 0 : won / leads * 100;
}

class _ReportsPageState extends State<_ReportsPage> {
  bool _annual = false;
  int _year = DateTime.now().year;
  int _month = DateTime.now().month;

  _Agg _sum(Iterable<_Lead> ls, _Store s) {
    final a = _Agg();
    for (final l in ls) {
      a.leads++;
      if (LeadStatus.isWon(l.status)) {
        a.won++;
        a.value += l.contract;
      }
      if (l.status == LeadStatus.completed) a.completed++;
      if (LeadStatus.isClosed(l.status)) a.lost++;
      a.collected += l.paid;
      final c = s.comOf(l.id);
      if (c != null && c.status != 'void') {
        a.commission += c.total;
        a.commissionPaid += c.paid;
      }
    }
    return a;
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    final years = {
      DateTime.now().year,
      ...s.leads.map((l) => l.created.year),
    }.toList()..sort((a, b) => b.compareTo(a));
    if (!years.contains(_year)) _year = years.first;
    final period = s.leads
        .where(
          (l) =>
              l.created.year == _year && (_annual || l.created.month == _month),
        )
        .toList();
    final t = _sum(period, s);
    final label = _annual
        ? '$_year'
        : '${monthName(DateTime(_year, _month))} $_year';

    final byRep = <String, List<_Lead>>{};
    final bySvc = <String, List<_Lead>>{};
    for (final l in period) {
      byRep.putIfAbsent(l.repUid, () => []).add(l);
      bySvc.putIfAbsent(l.service, () => []).add(l);
    }
    final repRows =
        byRep.entries.map((e) => MapEntry(e.key, _sum(e.value, s))).toList()
          ..sort((a, b) => b.value.value.compareTo(a.value.value));
    final svcRows =
        bySvc.entries.map((e) => MapEntry(e.key, _sum(e.value, s))).toList()
          ..sort((a, b) => b.value.value.compareTo(a.value.value));
    final monthRows = _annual
        ? [
            for (var m = 1; m <= 12; m++)
              MapEntry(m, _sum(period.where((l) => l.created.month == m), s)),
          ]
        : <MapEntry<int, _Agg>>[];

    List<DataRow> rows<K>(
      List<MapEntry<K, _Agg>> list,
      String Function(K) name,
    ) => [
      for (final e in list)
        DataRow(
          cells: [
            DataCell(Text(name(e.key), style: _white)),
            DataCell(Text('${e.value.leads}', style: _white)),
            DataCell(Text('${e.value.won}', style: _white)),
            DataCell(
              Text('${e.value.conv.toStringAsFixed(0)}%', style: _white),
            ),
            DataCell(
              Text(
                money(e.value.value, cents: false),
                style: const TextStyle(color: _cyan),
              ),
            ),
            DataCell(
              Text(money(e.value.collected, cents: false), style: _white),
            ),
            DataCell(Text(money(e.value.commission), style: _white)),
            DataCell(
              Text(
                money(e.value.commissionPaid),
                style: const TextStyle(color: _green),
              ),
            ),
          ],
        ),
    ];

    Widget table(String first, List<DataRow> r) => SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        headingTextStyle: const TextStyle(
          color: Colors.white54,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
        dividerThickness: 0.4,
        columns: [
          DataColumn(label: Text(first)),
          const DataColumn(label: Text('Leads'), numeric: true),
          const DataColumn(label: Text('Won'), numeric: true),
          const DataColumn(label: Text('Conv.'), numeric: true),
          const DataColumn(label: Text('Contract value'), numeric: true),
          const DataColumn(label: Text('Collected'), numeric: true),
          const DataColumn(label: Text('Commission'), numeric: true),
          const DataColumn(label: Text('Paid out'), numeric: true),
        ],
        rows: r,
      ),
    );

    void exportReport() {
      final out = <List<dynamic>>[
        ['Sales report', label],
        ['Basis', 'Leads grouped by submission date'],
        [],
        [
          'Leads',
          'Won',
          'Completed',
          'Lost / rejected',
          'Conversion %',
          'Contract value',
          'Customer paid (verified)',
          'Commission total',
          'Commission paid',
        ],
        [
          t.leads,
          t.won,
          t.completed,
          t.lost,
          t.conv.toStringAsFixed(1),
          t.value,
          t.collected,
          t.commission,
          t.commissionPaid,
        ],
        [],
        ['By representative'],
        [
          'Rep',
          'Leads',
          'Won',
          'Conversion %',
          'Contract value',
          'Collected',
          'Commission',
          'Paid out',
        ],
        for (final e in repRows)
          [
            s.repLabel(e.key, 'Unknown'),
            e.value.leads,
            e.value.won,
            e.value.conv.toStringAsFixed(1),
            e.value.value,
            e.value.collected,
            e.value.commission,
            e.value.commissionPaid,
          ],
        [],
        ['By service'],
        [
          'Service',
          'Leads',
          'Won',
          'Conversion %',
          'Contract value',
          'Collected',
          'Commission',
          'Paid out',
        ],
        for (final e in svcRows)
          [
            e.key,
            e.value.leads,
            e.value.won,
            e.value.conv.toStringAsFixed(1),
            e.value.value,
            e.value.collected,
            e.value.commission,
            e.value.commissionPaid,
          ],
        if (_annual) ...[
          [],
          ['By month'],
          [
            'Month',
            'Leads',
            'Won',
            'Conversion %',
            'Contract value',
            'Collected',
            'Commission',
            'Paid out',
          ],
          for (final e in monthRows)
            [
              monthName(DateTime(_year, e.key)),
              e.value.leads,
              e.value.won,
              e.value.conv.toStringAsFixed(1),
              e.value.value,
              e.value.collected,
              e.value.commission,
              e.value.commissionPaid,
            ],
        ],
      ];
      _export(
        context,
        'sales_report_${_annual ? '$_year' : '$_year-${_month.toString().padLeft(2, '0')}'}',
        out,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 10,
                runSpacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(value: false, label: Text('Monthly')),
                      ButtonSegment(value: true, label: Text('Annual')),
                    ],
                    selected: {_annual},
                    onSelectionChanged: (v) =>
                        setState(() => _annual = v.first),
                  ),
                  SizedBox(
                    width: 120,
                    child: DropdownButtonFormField<int>(
                      value: _year,
                      dropdownColor: _bgMid,
                      style: _white,
                      decoration: _deco('Year'),
                      items: [
                        for (final y in years)
                          DropdownMenuItem(value: y, child: Text('$y')),
                      ],
                      onChanged: (v) => setState(() => _year = v ?? _year),
                    ),
                  ),
                  if (!_annual)
                    SizedBox(
                      width: 140,
                      child: DropdownButtonFormField<int>(
                        value: _month,
                        dropdownColor: _bgMid,
                        style: _white,
                        decoration: _deco('Month'),
                        items: [
                          for (var m = 1; m <= 12; m++)
                            DropdownMenuItem(
                              value: m,
                              child: Text(monthName(DateTime(2000, m))),
                            ),
                        ],
                        onChanged: (v) => setState(() => _month = v ?? _month),
                      ),
                    ),
                  _Btn(
                    'Export report CSV',
                    Icons.download_rounded,
                    _accent,
                    exportReport,
                    filled: true,
                  ),
                  _Btn(
                    'Export leads CSV',
                    Icons.table_view_rounded,
                    _cyan,
                    period.isEmpty
                        ? null
                        : () => _export(
                            context,
                            'leads_$label'.replaceAll(' ', '_'),
                            _leadRows(s, period),
                          ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Leads are grouped by submission date. CSV files open directly in Excel.',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.45),
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        _Title('Summary · $label'),
        _Grid([
          _Kpi(
            'Leads submitted',
            '${t.leads}',
            Icons.assignment_outlined,
            _accent,
          ),
          _Kpi(
            'Jobs won',
            '${t.won}',
            Icons.emoji_events_outlined,
            _cyan,
            sub: '${t.conv.toStringAsFixed(0)}% conversion',
          ),
          _Kpi(
            'Completed',
            '${t.completed}',
            Icons.verified_outlined,
            _green,
            sub: '${t.lost} lost / rejected',
          ),
          _Kpi(
            'Contract value',
            money(t.value, cents: false),
            Icons.handshake_outlined,
            _amber,
          ),
          _Kpi(
            'Customer payments',
            money(t.collected, cents: false),
            Icons.account_balance_outlined,
            _cyan,
          ),
          _Kpi(
            'Commission total',
            money(t.commission),
            Icons.percent_rounded,
            _accent2,
          ),
          _Kpi(
            'Commission paid',
            money(t.commissionPaid),
            Icons.savings_outlined,
            _green,
          ),
          _Kpi(
            'Commission outstanding',
            money(math.max(0, t.commission - t.commissionPaid)),
            Icons.pending_actions_outlined,
            _orange,
          ),
        ]),
        if (_annual) ...[
          const _Title('Month by month'),
          _Card(
            child: table(
              'Month',
              rows<int>(monthRows, (m) => monthName(DateTime(_year, m))),
            ),
          ),
        ],
        const _Title('By representative'),
        _Card(
          child: repRows.isEmpty
              ? const _Empty(
                  Icons.groups_2_outlined,
                  'No leads in this period.',
                )
              : table(
                  'Representative',
                  rows<String>(repRows, (u) => s.repLabel(u, 'Unknown rep')),
                ),
        ),
        const _Title('By service'),
        _Card(
          child: svcRows.isEmpty
              ? const _Empty(
                  Icons.handyman_outlined,
                  'No leads in this period.',
                )
              : table('Service', rows<String>(svcRows, (x) => x)),
        ),
      ],
    );
  }
}
