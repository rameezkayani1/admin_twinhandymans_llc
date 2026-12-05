part of '../admin_sales_dashboard.dart';

class _Sidebar extends StatelessWidget {
  const _Sidebar(this.sel, this.onTap, this.store);
  final int sel;
  final ValueChanged<int> onTap;
  final _Store store;

  @override
  Widget build(BuildContext context) => Container(
    color: _bgMid,
    padding: const EdgeInsets.all(14),
    child: ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final newLeads = store.leads
            .where((l) => l.status == LeadStatus.submitted)
            .length;
        final toApprove = store.coms.where((c) => c.underReview > 0).length;
        final pendingReps = store.reps
            .where((r) => r.status == 'pending')
            .length;
        final badges = {1: newLeads, 2: toApprove, 3: pendingReps};
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(8, 6, 8, 16),
              child: Text(
                'Twins Handyman\nSales admin',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  height: 1.25,
                ),
              ),
            ),
            for (var i = 0; i < _sections.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: ListTile(
                  dense: true,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  tileColor: sel == i ? _accent.withOpacity(0.22) : null,
                  leading: Icon(
                    _sections[i].$1,
                    color: sel == i ? Colors.white : Colors.white60,
                  ),
                  title: Text(
                    _sections[i].$2,
                    style: TextStyle(
                      color: sel == i ? Colors.white : Colors.white70,
                      fontWeight: sel == i ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                  trailing: (badges[i] ?? 0) > 0
                      ? Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: _amber,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${badges[i]}',
                            style: const TextStyle(
                              color: Colors.black87,
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                            ),
                          ),
                        )
                      : null,
                  onTap: () => onTap(i),
                ),
              ),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(
                store.adminName,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white38, fontSize: 12),
              ),
            ),
          ],
        );
      },
    ),
  );
}
