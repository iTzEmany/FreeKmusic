import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import '../../l10n/l10n_ext.dart';

/// Asks how many seconds to skip at the start and cut at the end, the same for every selected track (R-394).
/// Null when cancelled; at least one of the two is above 0.
Future<({int start, int end})?> showBulkTrimDialog(BuildContext context) =>
    showDialog<({int start, int end})>(context: context, builder: (_) => const _BulkTrimDialog());

class _BulkTrimDialog extends StatefulWidget {
  const _BulkTrimDialog();

  @override
  State<_BulkTrimDialog> createState() => _BulkTrimDialogState();
}

class _BulkTrimDialogState extends State<_BulkTrimDialog> {
  final _start = TextEditingController(text: '0'), _end = TextEditingController(text: '0');

  @override
  void dispose() {
    _start.dispose();
    _end.dispose();
    super.dispose();
  }

  int get _s => int.tryParse(_start.text) ?? 0;
  int get _e => int.tryParse(_end.text) ?? 0;
  bool get _ok => _s > 0 || _e > 0;

  void _submit() {
    if (_ok) Navigator.of(context).pop((start: _s, end: _e));
  }

  Widget _field(TextEditingController c, String label, {bool last = false}) => TextField(
    controller: c,
    keyboardType: TextInputType.number,
    inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(5)],
    textInputAction: last ? TextInputAction.done : TextInputAction.next,
    decoration: InputDecoration(labelText: label),
    onChanged: (_) => setState(() {}),
    onSubmitted: last ? (_) => _submit() : null,
  );

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return AlertDialog(
      title: Text(l.bulkTrimTitle),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _field(_start, l.bulkTrimSkipStart),
          const SizedBox(height: CcDims.gap12),
          _field(_end, l.bulkTrimCutEnd, last: true),
          Text(l.bulkTrimNote, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l.cancel)),
        FilledButton(onPressed: _ok ? _submit : null, child: Text(l.bulkTrimApply)),
      ],
    );
  }
}
