import 'package:flutter/material.dart';
import 'api.dart';
import 'approver_requisitions.dart';
import 'models.dart';
import 'ui.dart';

/// Pending time extension requests (FR-AA-03).
class ExtensionsTab extends StatefulWidget {
  final VoidCallback onDecided;
  const ExtensionsTab({super.key, required this.onDecided});
  @override
  State<ExtensionsTab> createState() => _ExtensionsTabState();
}

class _ExtensionsTabState extends State<ExtensionsTab> {
  List<ApproverExtension>? _list;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final l = await Api.instance.approverExtensions();
      // Files that are already overdue first, then the longest-waiting request.
      l.sort((a, b) {
        if (a.overdue != b.overdue) return a.overdue ? -1 : 1;
        final x = a.submittedAt, y = b.submittedAt;
        if (x == null || y == null) return 0;
        return x.compareTo(y);
      });
      if (mounted) setState(() { _list = l; _error = ''; });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _review(ApproverExtension e) async {
    final msg = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (_) => ReviewExtensionSheet(e: e),
    );
    if (msg != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      widget.onDecided();
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = _list;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          if (_error.isNotEmpty) errorText(_error),
          if (list == null && _error.isEmpty) const Text('Loading…', style: TextStyle(color: kMuted)),
          if (list != null && list.isEmpty)
            const Text('No time extension requests are waiting for you.', style: TextStyle(color: kMuted)),
          for (final e in list ?? <ApproverExtension>[])
            Box(
              onTap: () => _review(e),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Text(e.fileCode, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  if (e.overdue)
                    const Pill('Overdue', bg: kPaleRed, fg: kRed)
                  else
                    Text(e.code, style: const TextStyle(color: kMuted, fontSize: 13)),
                ]),
                Text(e.fileTitle),
                const SizedBox(height: 4),
                Text(e.requestedBy, style: const TextStyle(color: kMuted, fontSize: 13)),
                Text('Due ${fmtDay(e.currentDueDate)} → asks for ${fmtDay(e.requestedNewDate)}',
                    style: const TextStyle(color: kMuted, fontSize: 13)),
                const SizedBox(height: 6),
                const Text('Review', style: TextStyle(fontWeight: FontWeight.w700, color: kLeaf)),
              ]),
            ),
        ],
      ),
    );
  }
}

class ReviewExtensionSheet extends StatefulWidget {
  final ApproverExtension e;
  const ReviewExtensionSheet({super.key, required this.e});
  @override
  State<ReviewExtensionSheet> createState() => _ReviewExtensionSheetState();
}

class _ReviewExtensionSheetState extends State<ReviewExtensionSheet> {
  final _remarks = TextEditingController();
  ExtensionContext? _ctx;
  String _ctxError = '';
  String _error = '';
  bool _busy = false;
  late DateTime _granted = widget.e.requestedNewDate ?? DateTime.now();

  @override
  void initState() {
    super.initState();
    Api.instance.extensionContext(widget.e.id).then((c) {
      if (mounted) setState(() => _ctx = c);
    }).catchError((Object e) {
      if (mounted) setState(() => _ctxError = e is ApiException ? e.message : 'Could not load details.');
    });
  }

  @override
  void dispose() {
    _remarks.dispose();
    super.dispose();
  }

  DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  Future<void> _pickDate() async {
    final due = widget.e.currentDueDate;
    final req = widget.e.requestedNewDate;
    if (due == null || req == null) return;
    final first = _day(due.toLocal()).add(const Duration(days: 1));
    final last = _day(req.toLocal());
    if (last.isBefore(first)) return;
    final picked = await showDatePicker(
      context: context,
      initialDate: _day(_granted.toLocal()).isBefore(first) ? first : _day(_granted.toLocal()),
      firstDate: first,
      lastDate: last,
      helpText: 'New due date (no later than requested)',
    );
    if (picked != null) setState(() => _granted = picked);
  }

  Future<void> _decide(String decision) async {
    if (_remarks.text.trim().isEmpty) {
      setState(() => _error = 'Remarks are required.');
      return;
    }
    final req = widget.e.requestedNewDate;
    final changed = decision == 'APPROVE' && req != null && _day(_granted.toLocal()) != _day(req.toLocal());
    setState(() { _busy = true; _error = ''; });
    try {
      final res = await Api.instance.decideExtension(widget.e.id, decision, _remarks.text.trim(),
          approvedNewDate: changed ? isoDay(_granted.toLocal()) : null);
      if (mounted) Navigator.of(context).pop(res.message);
    } on ApiException catch (e) {
      if (mounted) setState(() { _error = e.message; _busy = false; });
    }
  }

  Widget _row(String k, String v, {bool bad = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(k, style: const TextStyle(color: kMuted)),
          Text(v, style: TextStyle(fontWeight: FontWeight.w700, color: bad ? kRed : kInk)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final e = widget.e;
    final c = _ctx;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text(e.fileCode, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
              Text(e.code, style: const TextStyle(color: kMuted)),
            ]),
            Text(e.fileTitle),
            const SizedBox(height: 12),
            _row('Requested by', e.requestedBy),
            _row('Current due date', fmtDay(e.currentDueDate), bad: e.overdue),
            _row('Requested new date', fmtDay(e.requestedNewDate)),
            if (c != null) ...[
              _row('Extra days asked', '${c.extraDays}'),
              _row('Held for', '${c.daysHeld} day${c.daysHeld == 1 ? '' : 's'}'),
              _row('Earlier extensions', '${c.earlier} (${c.earlierApproved} approved)'),
              _row('Shelf', c.shelfLocation),
            ],
            const SizedBox(height: 8),
            const Text('Reason', style: TextStyle(color: kMuted, fontWeight: FontWeight.w600)),
            Text(e.reason),
            const Divider(height: 28),
            const Text('Applicant history', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            if (c != null) ApplicantPanel(h: c.applicant),
            if (c == null && _ctxError.isEmpty) const Text('Loading…', style: TextStyle(color: kMuted)),
            if (_ctxError.isNotEmpty) errorText(_ctxError),
            const Divider(height: 28),
            const Text('Date to grant', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            OutlinedButton.icon(
              onPressed: _pickDate,
              icon: const Icon(Icons.event),
              label: Text(fmtDay(_granted)),
            ),
            const Text('Pick an earlier date to approve with changes. Rejecting leaves the due date as it is.',
                style: TextStyle(color: kMuted, fontSize: 12.5)),
            const SizedBox(height: 12),
            const Text('Remarks (required)', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            TextField(controller: _remarks, maxLength: 500, maxLines: 3),
            QuickRemarks(
              items: const [
                'Extension justified by ongoing work.',
                'Approved. Please return the file by the new date.',
                'Please return the file now. No further extension.',
                'Reason given is not sufficient.',
              ],
              onPick: (t) => setState(() {
                final cur = _remarks.text.trim();
                _remarks.text = cur.isEmpty ? t : '$cur $t';
              }),
            ),
            if (_error.isNotEmpty) errorText(_error),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _busy ? null : () => _decide('REJECT'),
                  style: OutlinedButton.styleFrom(foregroundColor: kRed, side: const BorderSide(color: kRed)),
                  child: const Text('Reject'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: _busy ? null : () => _decide('APPROVE'),
                  child: Text(_busy ? 'Saving…' : 'Approve'),
                ),
              ),
            ]),
          ]),
        ),
      ),
    );
  }
}
