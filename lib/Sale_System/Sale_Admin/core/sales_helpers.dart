part of '../admin_sales_dashboard.dart';

// =========================================================
// SMALL HELPERS
// =========================================================
double _num(dynamic v) => v is num ? v.toDouble() : 0;
double _r2(double v) => (v * 100).roundToDouble() / 100;
DateTime? _ts(dynamic v) => v is Timestamp ? v.toDate() : null;
String _iso(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
String _pct(double rate) {
  final p = rate * 100;
  return '${p == p.roundToDouble() ? p.toStringAsFixed(0) : p.toStringAsFixed(1)}%';
}

/// Rates are stored as a fraction (0.10). Older data may hold 10 → normalise.
double _normRate(dynamic v, double fallback) {
  if (v is! num) return fallback;
  final d = v.toDouble();
  return d > 1 ? d / 100 : d;
}

void _toast(BuildContext c, String m, {bool error = false}) {
  if (!c.mounted) return;
  ScaffoldMessenger.of(c).showSnackBar(
    SnackBar(
      content: Text(m),
      behavior: SnackBarBehavior.floating,
      backgroundColor: error
          ? const Color(0xFFB3261E)
          : const Color(0xFF1F7A5A),
    ),
  );
}

String _csv(List<List<dynamic>> rows) => rows
    .map(
      (r) => r
          .map((c) {
            final s = (c ?? '').toString();
            return (s.contains(',') || s.contains('"') || s.contains('\n'))
                ? '"${s.replaceAll('"', '""')}"'
                : s;
          })
          .join(','),
    )
    .join('\r\n');

Future<void> _export(
  BuildContext c,
  String name,
  List<List<dynamic>> rows,
) async {
  final text = '\uFEFF${_csv(rows)}'; // BOM → Excel reads UTF-8 correctly
  try {
    await FileSaver.instance.saveFile(
      name: name,
      bytes: Uint8List.fromList(utf8.encode(text)),
      // name: 'csv',
      mimeType: MimeType.csv,
    );
    _toast(c, 'Exported $name.csv');
  } catch (_) {
    await Clipboard.setData(ClipboardData(text: text));
    _toast(c, 'Download not available here – CSV copied to clipboard');
  }
}

Color _comColor(String s) {
  switch (s) {
    case 'paid':
      return _green;
    case 'approved':
    case 'partially_paid':
      return _cyan;
    case 'payable':
      return _amber;
    case 'void':
      return _red;
    default:
      return const Color(0xFF9DB2D6);
  }
}

String _comLabel(String s) =>
    const {
      'pending': 'Awaiting customer payment',
      'payable': 'Needs approval',
      'approved': 'Approved',
      'partially_paid': 'Partially paid',
      'paid': 'Paid',
      'void': 'Void',
    }[s] ??
    s;
