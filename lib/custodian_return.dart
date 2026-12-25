import 'package:flutter/material.dart';
import 'api.dart';
import 'barcode_input.dart';
import 'models.dart';
import 'ui.dart';

/// UC-07 and UC-17: a file comes back. Scan it, check its condition, and record it.
/// Damaged files or missing sheets need a short report, which alerts the authorities.
class ReturnTab extends StatefulWidget {
  final Future<void> Function() onRefresh;
  const ReturnTab({super.key, required this.onRefresh});
  @override
  State<ReturnTab> createState() => _ReturnTabState();
}

class _ReturnTabState extends State<ReturnTab> {
  final _code = TextEditingController();
  final _description = TextEditingController();
  final _extent = TextEditingController();
  ReturnLookup? _lookup;
  ReturnResult? _done;
  String _condition = 'INTACT';
  String _error = '';
  bool _busy = false;

  @override
  void dispose() {
    _code.dispose();
    _description.dispose();
    _extent.dispose();
    super.dispose();
  }

  void _reset() {
    setState(() {
      _code.clear();
      _description.clear();
      _extent.clear();
      _lookup = null;
      _done = null;
      _condition = 'INTACT';
      _error = '';
    });
  }

  Future<void> _find() async {
    final c = _code.text.trim();
    if (c.isEmpty) return;
    setState(() { _busy = true; _error = ''; _lookup = null; });
    try {
      final l = await Api.instance.returnLookup(c);
      if (mounted) setState(() { _lookup = l; _busy = false; });
    } on ApiException catch (e) {
      if (mounted) setState(() { _error = e.message; _busy = false; });
    }
  }

  Future<void> _record() async {
    final damaged = _condition != 'INTACT';
    if (damaged && (_description.text.trim().isEmpty || _extent.text.trim().isEmpty)) {
      setState(() => _error = 'Describe the damage and say how much of the file is affected.');
      return;
    }
    setState(() { _busy = true; _error = ''; });
    try {
      final r = await Api.instance.returnFile(
        _lookup!.fileCode,
        _condition,
        description: damaged ? _description.text.trim() : null,
        extent: damaged ? _extent.text.trim() : null,
      );
      if (mounted) setState(() { _done = r; _busy = false; });
      await widget.onRefresh();
    } on ApiException catch (e) {
      if (mounted) setState(() { _error = e.message; _busy = false; });
    }
  }

  Widget _conditionChoice(String value, String label) => ChoiceChip(
        label: Text(label),
        selected: _condition == value,
        onSelected: (_) => setState(() { _condition = value; _error = ''; }),
      );

  @override
  Widget build(BuildContext context) {
    final l = _lookup;
    final done = _done;
    final damaged = _condition != 'INTACT';
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('Receive a file', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        const Text('Scan the barcode on the returned file, check its condition, then record the return.',
            style: TextStyle(color: kMuted)),
        const SizedBox(height: 16),
        if (done != null)
          Box(
            color: done.damageReported ? kPaleAmber : kPaleGreen,
            borderColor: done.damageReported ? kPaleAmber : kPaleGreen,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(done.damageReported ? 'Return recorded with a damage report' : 'Return recorded',
                  style: TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w800, color: done.damageReported ? kAmber : kLeaf)),
              const SizedBox(height: 6),
              Text(done.message),
              const SizedBox(height: 6),
              Text('Re-shelve at: ${done.location}', style: const TextStyle(fontWeight: FontWeight.w700)),
              if (done.damageReported)
                const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: Text('The approver, auditors and executives have been alerted.',
                      style: TextStyle(color: kMuted)),
                ),
              const SizedBox(height: 12),
              FilledButton(onPressed: _reset, child: const Text('Next return')),
            ]),
          )
        else ...[
          BarcodeField(
            controller: _code,
            label: 'File barcode',
            hint: 'e.g. LND-118',
            scanTitle: 'Scan the label on the returned file',
            onChanged: (_) => setState(() { _lookup = null; _error = ''; }),
            onEntered: _find,
          ),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: _busy ? null : _find, child: Text(_busy && l == null ? 'Looking…' : 'Find this file')),
          if (_error.isNotEmpty && l == null) errorText(_error),
          if (l != null) ...[
            const SizedBox(height: 12),
            Box(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Text(l.fileCode, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
                  l.overdue
                      ? Pill('Overdue ${l.daysLate}d', bg: kPaleRed, fg: kRed)
                      : const Pill('On time', bg: kPaleGreen, fg: kLeaf),
                ]),
                Text(l.fileTitle),
                const SizedBox(height: 6),
                Text('Held by ${l.holder}${l.holderDivision == null ? '' : ' · ${l.holderDivision}'}',
                    style: const TextStyle(color: kMuted)),
                Text('Taken ${fmtWhen(l.checkedOutAt)} · due ${fmtDay(l.dueDate)}',
                    style: const TextStyle(color: kMuted)),
                Text('Shelf: ${l.location}', style: const TextStyle(color: kMuted)),
                if (l.extensionPending)
                  const Padding(
                    padding: EdgeInsets.only(top: 6),
                    child: Text('An extension request is waiting. It will be closed when you record this return.',
                        style: TextStyle(color: kAmber, fontSize: 13)),
                  ),
              ]),
            ),
            const SizedBox(height: 8),
            const Text('Condition of the file', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Wrap(spacing: 8, children: [
              _conditionChoice('INTACT', 'Intact'),
              _conditionChoice('DAMAGED', 'Damaged'),
              _conditionChoice('MISSING_SHEETS', 'Missing sheets'),
            ]),
            if (damaged) ...[
              const SizedBox(height: 12),
              const Text('What is wrong? (required)', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              TextField(controller: _description, maxLength: 500, maxLines: 3),
              const Text('How much of the file is affected? (required)', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              TextField(
                controller: _extent,
                maxLength: 300,
                decoration: const InputDecoration(hintText: 'e.g. 3 sheets torn, water stain on the cover'),
              ),
            ],
            if (_error.isNotEmpty) errorText(_error),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: _busy ? null : _record,
              child: Text(_busy ? 'Saving…' : (damaged ? 'Record return and report damage' : 'Record return')),
            ),
          ],
        ],
      ],
    );
  }
}
