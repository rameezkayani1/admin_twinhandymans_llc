part of '../admin_sales_dashboard.dart';

// =========================================================
// DIALOG FORM (one reusable form for every admin action)
// =========================================================
class _F {
  const _F(
    this.key,
    this.label, {
    this.initial = '',
    this.number = false,
    this.options,
    this.lines = 1,
    this.date = false,
    this.check = false,
    this.required = true,
    this.suffix,
  });
  final String key, label, initial;
  final bool number, date, check, required;
  final Map<String, String>? options;
  final int lines;
  final String? suffix;
}

InputDecoration _deco(
  String label, {
  String? error,
  String? suffix,
  IconData? icon,
}) {
  OutlineInputBorder b(Color c, [double w = 1]) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: BorderSide(color: c, width: w),
  );
  return InputDecoration(
    labelText: label,
    labelStyle: TextStyle(color: Colors.white.withOpacity(0.7)),
    floatingLabelStyle: const TextStyle(color: Colors.white),
    prefixIcon: icon == null ? null : Icon(icon, color: Colors.white70),
    suffixText: suffix,
    suffixStyle: const TextStyle(color: Colors.white70),
    errorText: error,
    filled: true,
    fillColor: Colors.white.withOpacity(0.08),
    contentPadding: const EdgeInsets.symmetric(vertical: 15, horizontal: 14),
    enabledBorder: b(Colors.white.withOpacity(0.18)),
    border: b(Colors.white.withOpacity(0.18)),
    focusedBorder: b(_accent, 1.6),
    errorBorder: b(_red),
    focusedErrorBorder: b(_red, 1.6),
  );
}

Future<Map<String, String>?> _form(
  BuildContext context,
  String title,
  List<_F> fields, {
  String confirm = 'Save',
  String? message,
  Color color = _accent,
}) {
  final vals = {for (final f in fields) f.key: f.initial};
  final ctrls = {
    for (final f in fields)
      if (!f.date && !f.check && f.options == null)
        f.key: TextEditingController(text: f.initial),
  };
  String? error;
  return showDialog<Map<String, String>>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, set) {
        Widget field(_F f) {
          if (f.check) {
            return CheckboxListTile(
              value: vals[f.key] == 'true',
              onChanged: (v) => set(() => vals[f.key] = '${v ?? false}'),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              activeColor: _accent,
              title: Text(
                f.label,
                style: const TextStyle(color: Colors.white70, fontSize: 13.5),
              ),
            );
          }
          if (f.options != null) {
            final cur = f.options!.containsKey(vals[f.key])
                ? vals[f.key]
                : f.options!.keys.first;
            vals[f.key] = cur!;
            return DropdownButtonFormField<String>(
              value: cur,
              isExpanded: true,
              dropdownColor: _bgMid,
              style: _white,
              iconEnabledColor: Colors.white70,
              decoration: _deco(f.label),
              items: [
                for (final e in f.options!.entries)
                  DropdownMenuItem(
                    value: e.key,
                    child: Text(e.value, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (v) => set(() => vals[f.key] = v ?? cur),
            );
          }
          if (f.date) {
            return InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () async {
                final init =
                    DateTime.tryParse(vals[f.key] ?? '') ?? DateTime.now();
                final p = await showDatePicker(
                  context: ctx,
                  initialDate: init,
                  firstDate: DateTime(2020),
                  lastDate: DateTime.now().add(const Duration(days: 365)),
                  builder: (c, child) => Theme(
                    data: ThemeData.dark().copyWith(
                      colorScheme: const ColorScheme.dark(
                        primary: _accent,
                        surface: _bgMid,
                      ),
                    ),
                    child: child!,
                  ),
                );
                if (p != null) set(() => vals[f.key] = _iso(p));
              },
              child: InputDecorator(
                decoration: _deco(f.label, icon: Icons.event_outlined),
                child: Text(
                  vals[f.key]!.isEmpty
                      ? 'Select date'
                      : fmtDate(DateTime.parse(vals[f.key]!)),
                  style: _white,
                ),
              ),
            );
          }
          return TextField(
            controller: ctrls[f.key],
            minLines: f.lines,
            maxLines: f.lines,
            style: _white,
            cursorColor: Colors.white,
            keyboardType: f.number
                ? const TextInputType.numberWithOptions(decimal: true)
                : (f.lines > 1 ? TextInputType.multiline : TextInputType.text),
            decoration: _deco(f.label, suffix: f.suffix),
          );
        }

        void submit() {
          final out = <String, String>{};
          for (final f in fields) {
            var v = (ctrls[f.key]?.text ?? vals[f.key] ?? '').trim();
            if (f.number) {
              v = v.replaceAll(',', '');
              if (v.isEmpty && !f.required) {
                out[f.key] = '';
                continue;
              }
              final n = double.tryParse(v);
              if (n == null || n < 0) {
                set(() => error = '${f.label}: enter a valid number');
                return;
              }
            } else if (f.required && !f.check && v.isEmpty) {
              set(() => error = '${f.label} is required');
              return;
            }
            out[f.key] = v;
          }
          Navigator.of(ctx).pop(out);
        }

        return AlertDialog(
          backgroundColor: _bgMid,
          insetPadding: const EdgeInsets.all(16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: BorderSide(color: Colors.white.withOpacity(0.15)),
          ),
          title: Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 19,
            ),
          ),
          content: SizedBox(
            width: 400,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (message != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Text(
                        message,
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.72),
                          fontSize: 13.5,
                          height: 1.4,
                        ),
                      ),
                    ),
                  for (final f in fields)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: field(f),
                    ),
                  if (error != null)
                    Text(
                      error!,
                      style: const TextStyle(
                        color: Color(0xFFFFB4B4),
                        fontSize: 13,
                      ),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text(
                'Cancel',
                style: TextStyle(color: Colors.white70),
              ),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: color,
                foregroundColor: Colors.black87,
              ),
              onPressed: submit,
              child: Text(
                confirm,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        );
      },
    ),
  );
}

Future<bool> _confirm(
  BuildContext c,
  String title,
  String msg, {
  Color color = _accent,
  String ok = 'Confirm',
}) async {
  final r = await showDialog<bool>(
    context: c,
    builder: (ctx) => AlertDialog(
      backgroundColor: _bgMid,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: Colors.white.withOpacity(0.15)),
      ),
      title: Text(
        title,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: 19,
        ),
      ),
      content: Text(
        msg,
        style: TextStyle(color: Colors.white.withOpacity(0.75), height: 1.4),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancel', style: TextStyle(color: Colors.white70)),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: color,
            foregroundColor: Colors.black87,
          ),
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(ok, style: const TextStyle(fontWeight: FontWeight.w800)),
        ),
      ],
    ),
  );
  return r == true;
}

/// Runs a write with a spinner-free try/catch + toast.
Future<void> _guard(
  BuildContext c,
  Future<void> Function() job,
  String ok,
) async {
  try {
    await job();
    _toast(c, ok);
  } on FirebaseException catch (e) {
    _toast(
      c,
      e.code == 'permission-denied'
          ? 'Permission denied. Check the admin Firestore rules.'
          : 'Failed: ${e.message ?? e.code}',
      error: true,
    );
  } catch (e) {
    _toast(c, 'Failed: $e', error: true);
  }
}
