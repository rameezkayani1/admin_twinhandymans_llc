part of '../admin_sales_dashboard.dart';

// =========================================================
// 5 · PROMOS & SETTINGS
// =========================================================
class _SettingsPage extends StatelessWidget {
  const _SettingsPage(this.s);
  final _Store s;

  Future<void> _rate(BuildContext c) async {
    final r = await _form(
      c,
      'Default commission rate',
      [
        _F(
          'rate',
          'Rate',
          initial: (s.defaultRate * 100).toStringAsFixed(
            s.defaultRate * 100 % 1 == 0 ? 0 : 1,
          ),
          number: true,
          suffix: '%',
        ),
      ],
      message:
          'Used for reps without a custom rate. Existing commissions keep their own rate.',
    );
    if (r == null || !c.mounted) return;
    final v = double.parse(r['rate']!);
    if (v > 100) {
      _toast(c, 'Rate must be 0–100', error: true);
      return;
    }
    await _guard(c, () => s.saveDefaultRate(v / 100), 'Default rate saved');
  }

  Future<void> _addMember(BuildContext c) async {
    final r = await _form(c, 'Add estimator / project manager', [
      const _F('name', 'Full name'),
    ], confirm: 'Add');
    if (r == null || !c.mounted) return;
    final n = r['name']!;
    if (s.estimators.contains(n)) return;
    await _guard(c, () => s.saveEstimators([...s.estimators, n]), 'Added');
  }

  Future<void> _promo(BuildContext c) async {
    final r = await _form(
      c,
      'New promotion',
      [
        const _F('title', 'Title'),
        const _F('body', 'Message', lines: 4),
        const _F(
          'notify',
          'Also send as a notification to all approved reps',
          check: true,
          initial: 'true',
        ),
      ],
      confirm: 'Publish',
      color: _green,
    );
    if (r == null || !c.mounted) return;
    await _guard(
      c,
      () => s.createPromo(r['title']!, r['body']!, r['notify'] == 'true'),
      'Promotion published',
    );
  }

  @override
  Widget build(BuildContext context) {
    final team = _Card(
      title: 'Estimators & project managers',
      icon: Icons.engineering_outlined,
      trailing: TextButton.icon(
        onPressed: () => _addMember(context),
        icon: const Icon(Icons.add, size: 16),
        label: const Text('Add'),
      ),
      child: s.estimators.isEmpty
          ? const Text(
              'No team members yet. Add people so you can assign leads to them.',
              style: TextStyle(color: Colors.white54, height: 1.4),
            )
          : Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final e in s.estimators)
                  InputChip(
                    label: Text(e),
                    labelStyle: _white,
                    backgroundColor: Colors.white.withOpacity(0.08),
                    side: BorderSide(color: Colors.white.withOpacity(0.15)),
                    deleteIconColor: Colors.white70,
                    onDeleted: () => _guard(
                      context,
                      () => s.saveEstimators(
                        s.estimators.where((x) => x != e).toList(),
                      ),
                      'Removed',
                    ),
                  ),
              ],
            ),
    );
    final rate = _Card(
      title: 'Commission defaults',
      icon: Icons.percent_rounded,
      trailing: TextButton(
        onPressed: () => _rate(context),
        child: const Text('Edit'),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            _pct(s.defaultRate),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 34,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: 6),
              child: Text(
                'of the approved contract value, released as the customer\'s verified payments come in. Individual rates are set per rep.',
                style: TextStyle(
                  color: Colors.white54,
                  fontSize: 12.5,
                  height: 1.4,
                ),
              ),
            ),
          ),
        ],
      ),
    );
    final promos = _Card(
      title: 'Promotions',
      icon: Icons.campaign_outlined,
      trailing: TextButton.icon(
        onPressed: () => _promo(context),
        icon: const Icon(Icons.add, size: 16),
        label: const Text('New'),
      ),
      child: s.promos.isEmpty
          ? const Text(
              'No promotions yet. Published promos appear in every rep\'s portal.',
              style: TextStyle(color: Colors.white54, height: 1.4),
            )
          : Column(
              children: [
                for (final p in s.promos)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      '${p['title'] ?? ''}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      '${p['body'] ?? ''}',
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white60),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Switch(
                          value: p['active'] == true,
                          activeColor: _green,
                          onChanged: (v) => _guard(
                            context,
                            () => s.db.collection('promos').doc(p['id']).update(
                              {'active': v},
                            ),
                            v ? 'Promo is live' : 'Promo hidden',
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, color: _red),
                          onPressed: () async {
                            if (await _confirm(
                                  context,
                                  'Delete promotion',
                                  'Remove "${p['title']}"?',
                                  color: _red,
                                  ok: 'Delete',
                                ) &&
                                context.mounted) {
                              await _guard(
                                context,
                                () => s.db
                                    .collection('promos')
                                    .doc(p['id'])
                                    .delete(),
                                'Deleted',
                              );
                            }
                          },
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
    return LayoutBuilder(
      builder: (_, b) {
        final two = b.maxWidth >= 860;
        return two
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      children: [rate, const SizedBox(height: 12), team],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: promos),
                ],
              )
            : Column(
                children: [
                  rate,
                  const SizedBox(height: 12),
                  team,
                  const SizedBox(height: 12),
                  promos,
                ],
              );
      },
    );
  }
}
