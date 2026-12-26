import 'package:flutter/material.dart';
import 'api.dart';
import 'models.dart';
import 'ui.dart';

Pill _transferPill(String status) {
  switch (status) {
    case 'ACCEPTED':
      return const Pill('Accepted', bg: kPaleGreen, fg: kLeaf);
    case 'DECLINED':
      return const Pill('Declined', bg: kPaleRed, fg: kRed);
    case 'EXPIRED':
      return const Pill('No answer', bg: kPaleRed, fg: kRed);
    case 'CANCELLED':
      return const Pill('Cancelled', bg: kLine, fg: kMuted);
    default:
      return const Pill('Waiting', bg: kPaleAmber, fg: kAmber);
  }
}

/// Officer: the files I hold. From here I can ask for more time (UC-13), hand a file to a colleague (UC-15),
/// answer a colleague's offer, and report a lost, misplaced or damaged file (UC-16).
class LoansScreen extends StatefulWidget {
  const LoansScreen({super.key});
  @override
  State<LoansScreen> createState() => _LoansScreenState();
}

class _LoansScreenState extends State<LoansScreen> {
  List<ActiveLoan>? _loans;
  List<OfficerExtension> _exts = [];
  TransfersBundle? _transfers;
  List<IssueItem> _issues = [];
  String _error = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// Each part loads on its own, so one failing does not blank the page.
  Future<void> _load() async {
    try {
      final l = await Api.instance.myLoans();
      final e = await Api.instance.myExtensions();
      if (mounted) setState(() { _loans = l; _exts = e; _error = ''; });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
    try {
      final t = await Api.instance.myTransfers();
      if (mounted) setState(() => _transfers = t);
    } catch (_) {}
    try {
      final i = await Api.instance.myIssues();
      if (mounted) setState(() => _issues = i);
    } catch (_) {}
  }

  void _toast(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _sheet(Widget sheet) async {
    final msg = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (_) => sheet,
    );
    if (msg != null && mounted) {
      _toast(msg);
      _load();
    }
  }

  Future<void> _answer(TransferItem t, String action, String done) async {
    try {
      await Api.instance.answerTransfer(t.id, action);
      if (mounted) _toast(done);
    } on ApiException catch (e) {
      if (mounted) _toast(e.message);
    }
    if (mounted) _load();
  }

  Widget _heading(String text) => Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 8),
        child: Text(text, style: const TextStyle(color: kMuted, fontWeight: FontWeight.w600)),
      );

  @override
  Widget build(BuildContext context) {
    final loans = _loans;
    final incoming = _transfers?.incoming ?? const <TransferItem>[];
    final outgoing = (_transfers?.outgoing ?? const <TransferItem>[]).take(8).toList();
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          const Text('My loans', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          if (_error.isNotEmpty) errorText(_error),

          // ---- files colleagues want to hand to me
          if (incoming.isNotEmpty) ...[
            _heading('Waiting for your answer'),
            for (final t in incoming)
              Box(
                color: kPaleAmber,
                borderColor: kPaleAmber,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${t.fileCode} · ${t.fileTitle}', style: const TextStyle(fontWeight: FontWeight.w800)),
                  Text('${t.fromOfficer} wants to hand you this file. Due ${fmtDay(t.dueDate)}.'),
                  if ((t.note ?? '').isNotEmpty) Text('“${t.note}”', style: const TextStyle(color: kMuted)),
                  Text('Answer within ${fmtWait(minutesUntil(t.expiresAt))}',
                      style: const TextStyle(color: kAmber, fontSize: 12.5, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 10),
                  Row(children: [
                    Expanded(
                      child: FilledButton(
                        onPressed: () => _answer(t, 'accept', 'You now hold ${t.fileCode}.'),
                        child: const Text('Accept'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _answer(t, 'decline', 'Declined.'),
                        child: const Text('Decline'),
                      ),
                    ),
                  ]),
                ]),
              ),
          ],

          // ---- files I hold
          _heading('Files I hold'),
          if (loans == null && _error.isEmpty) const Text('Loading…', style: TextStyle(color: kMuted)),
          if (loans != null && loans.isEmpty)
            const Text('You are not holding any files right now.', style: TextStyle(color: kMuted)),
          for (final l in loans ?? <ActiveLoan>[])
            Box(
              borderColor: l.overdue ? kRed : kLine,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Text(l.fileCode, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  l.overdue
                      ? Pill('Overdue ${-l.daysLeft}d', bg: kPaleRed, fg: kRed)
                      : Pill('${l.daysLeft} day${l.daysLeft == 1 ? '' : 's'} left', bg: kPaleGreen, fg: kLeaf),
                ]),
                Text(l.fileTitle),
                Text('Due ${fmtDay(l.dueDate)} · ${l.location}', style: const TextStyle(color: kMuted, fontSize: 13)),
                if (l.openIssues > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Pill('${l.openIssues} problem${l.openIssues == 1 ? '' : 's'} reported',
                        bg: kPaleRed, fg: kRed),
                  ),
                const SizedBox(height: 10),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  if (l.extensionStatus == 'PENDING')
                    const Pill('Extension waiting', bg: kPaleAmber, fg: kAmber)
                  else
                    OutlinedButton(onPressed: () => _sheet(_ExtensionSheet(loan: l)), child: const Text('More time')),
                  if (l.transferPending)
                    const Pill('Transfer waiting', bg: kPaleAmber, fg: kAmber)
                  else
                    OutlinedButton(onPressed: () => _sheet(_TransferSheet(loan: l)), child: const Text('Transfer')),
                  TextButton(
                    onPressed: () => _sheet(_IssueSheet(loan: l)),
                    style: TextButton.styleFrom(foregroundColor: kRed),
                    child: const Text('Report a problem'),
                  ),
                ]),
              ]),
            ),

          // ---- transfers I asked for
          if (outgoing.isNotEmpty) ...[
            _heading('Transfers I asked for'),
            for (final t in outgoing)
              Box(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Text('${t.fileCode} → ${t.toOfficer}', style: const TextStyle(fontWeight: FontWeight.w700)),
                    _transferPill(t.status),
                  ]),
                  Text(fmtWhen(t.requestedAt), style: const TextStyle(color: kMuted, fontSize: 13)),
                  if (t.status == 'PENDING')
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: () => _answer(t, 'cancel', 'Transfer cancelled.'),
                        child: const Text('Cancel this request'),
                      ),
                    ),
                ]),
              ),
          ],

          // ---- extensions
          if (_exts.isNotEmpty) ...[
            _heading('Extension requests'),
            for (final e in _exts)
              Box(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Text('${e.fileCode} · ${e.code}', style: const TextStyle(fontWeight: FontWeight.w700)),
                    statusPill(e.status),
                  ]),
                  Text(
                    e.status == 'APPROVED'
                        ? 'New due date: ${fmtDay(e.approvedNewDate ?? e.requestedNewDate)}'
                        : 'Asked for: ${fmtDay(e.requestedNewDate)}',
                    style: const TextStyle(color: kMuted, fontSize: 13),
                  ),
                  if ((e.remarks ?? '').isNotEmpty) Text('Approver: ${e.remarks}', style: const TextStyle(fontSize: 13)),
                ]),
              ),
          ],

          // ---- my problem reports
          if (_issues.isNotEmpty) ...[
            _heading('Problems I reported'),
            for (final i in _issues.take(8))
              Box(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Text('${i.fileCode} · ${issueLabel(i.issueType)}',
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    i.status == 'RESOLVED'
                        ? const Pill('Closed', bg: kPaleGreen, fg: kLeaf)
                        : const Pill('Open', bg: kPaleAmber, fg: kAmber),
                  ]),
                  Text(i.description, style: const TextStyle(fontSize: 13)),
                  if ((i.resolutionNote ?? '').isNotEmpty)
                    Text('Record room: ${i.resolutionNote}', style: const TextStyle(color: kLeaf, fontSize: 13)),
                ]),
              ),
          ],
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------ ask for more time (UC-13)

class _ExtensionSheet extends StatefulWidget {
  final ActiveLoan loan;
  const _ExtensionSheet({required this.loan});
  @override
  State<_ExtensionSheet> createState() => _ExtensionSheetState();
}

class _ExtensionSheetState extends State<_ExtensionSheet> {
  final _reason = TextEditingController();
  DateTime? _date;
  String _error = '';
  bool _busy = false;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final due = widget.loan.dueDate?.toLocal() ?? DateTime.now();
    final base = DateTime(due.year, due.month, due.day);
    // A new date must be after the current due date, and after today if the loan is already overdue.
    final today = DateTime.now();
    final startFrom = base.isAfter(today) ? base : DateTime(today.year, today.month, today.day);
    final first = startFrom.add(const Duration(days: 1));
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? first,
      firstDate: first,
      lastDate: first.add(const Duration(days: 90)),
      helpText: 'New return date',
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _submit() async {
    if (_date == null) {
      setState(() => _error = 'Choose the new return date.');
      return;
    }
    if (_reason.text.trim().isEmpty) {
      setState(() => _error = 'Say why you need more time.');
      return;
    }
    setState(() { _busy = true; _error = ''; });
    try {
      await Api.instance.requestExtension(widget.loan.custodyId, isoDay(_date!), _reason.text.trim());
      if (mounted) Navigator.of(context).pop('Extension request sent to your approver.');
    } on ApiException catch (e) {
      if (mounted) setState(() { _error = e.message; _busy = false; });
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(widget.loan.fileCode, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
              Text(widget.loan.fileTitle),
              Text('Current due date: ${fmtDay(widget.loan.dueDate)}', style: const TextStyle(color: kMuted, fontSize: 13)),
              const SizedBox(height: 16),
              const Text('New return date', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              OutlinedButton.icon(
                onPressed: _pick,
                icon: const Icon(Icons.event),
                label: Text(_date == null ? 'Choose a date' : fmtDay(_date)),
              ),
              const SizedBox(height: 14),
              const Text('Reason', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              TextField(controller: _reason, maxLength: 500, maxLines: 3),
              if (_error.isNotEmpty) errorText(_error),
              const SizedBox(height: 8),
              FilledButton(onPressed: _busy ? null : _submit, child: Text(_busy ? 'Sending…' : 'Send request')),
            ]),
          ),
        ),
      );
}

// ------------------------------------------------------------------ hand the file to a colleague (UC-15)

class _TransferSheet extends StatefulWidget {
  final ActiveLoan loan;
  const _TransferSheet({required this.loan});
  @override
  State<_TransferSheet> createState() => _TransferSheetState();
}

class _TransferSheetState extends State<_TransferSheet> {
  final _search = TextEditingController();
  final _note = TextEditingController();
  List<Colleague>? _people;
  int? _chosen;
  String _error = '';
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    Api.instance.colleagues().then((p) {
      if (mounted) setState(() => _people = p);
    }).catchError((Object e) {
      if (mounted) setState(() => _error = e is ApiException ? e.message : 'Could not load colleagues.');
    });
  }

  @override
  void dispose() {
    _search.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_chosen == null) {
      setState(() => _error = 'Choose who should receive the file.');
      return;
    }
    setState(() { _busy = true; _error = ''; });
    try {
      await Api.instance.requestTransfer(widget.loan.custodyId, _chosen!, _note.text.trim());
      if (mounted) Navigator.of(context).pop('Offer sent. The file stays with you until they accept.');
    } on ApiException catch (e) {
      if (mounted) setState(() { _error = e.message; _busy = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = _search.text.trim().toLowerCase();
    final shown = (_people ?? const <Colleague>[])
        .where((p) => q.isEmpty || p.name.toLowerCase().contains(q) || (p.division ?? '').toLowerCase().contains(q))
        .toList();
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Hand over ${widget.loan.fileCode}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            Text(widget.loan.fileTitle),
            const SizedBox(height: 4),
            const Text('The other officer must accept. The due date does not change.',
                style: TextStyle(color: kMuted, fontSize: 13)),
            const SizedBox(height: 14),
            TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(hintText: 'Search by name or division', prefixIcon: Icon(Icons.search)),
            ),
            const SizedBox(height: 8),
            if (_people == null && _error.isEmpty) const Text('Loading…', style: TextStyle(color: kMuted)),
            if (_people != null && shown.isEmpty) const Text('No one matches.', style: TextStyle(color: kMuted)),
            for (final p in shown)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Icon(_chosen == p.id ? Icons.radio_button_checked : Icons.radio_button_off,
                    color: _chosen == p.id ? kLeaf : kMuted),
                title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text(p.division ?? ''),
                onTap: () => setState(() { _chosen = p.id; _error = ''; }),
              ),
            const SizedBox(height: 8),
            const Text('Note (optional)', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            TextField(controller: _note, maxLength: 300, maxLines: 2),
            if (_error.isNotEmpty) errorText(_error),
            const SizedBox(height: 8),
            FilledButton(onPressed: _busy ? null : _send, child: Text(_busy ? 'Sending…' : 'Send offer')),
          ]),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------ report a problem (UC-16)

class _IssueSheet extends StatefulWidget {
  final ActiveLoan loan;
  const _IssueSheet({required this.loan});
  @override
  State<_IssueSheet> createState() => _IssueSheetState();
}

class _IssueSheetState extends State<_IssueSheet> {
  final _description = TextEditingController();
  String _type = 'LOST';
  String _error = '';
  bool _busy = false;

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_description.text.trim().length < 5) {
      setState(() => _error = 'Describe the problem in a few words.');
      return;
    }
    setState(() { _busy = true; _error = ''; });
    try {
      await Api.instance.reportIssue(widget.loan.custodyId, _type, _description.text.trim());
      if (mounted) Navigator.of(context).pop('Reported. The record room and your approver have been told.');
    } on ApiException catch (e) {
      if (mounted) setState(() { _error = e.message; _busy = false; });
    }
  }

  Widget _chip(String value, String label) => ChoiceChip(
        label: Text(label),
        selected: _type == value,
        onSelected: (_) => setState(() => _type = value),
      );

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Report a problem with ${widget.loan.fileCode}',
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              Text(widget.loan.fileTitle),
              const SizedBox(height: 14),
              const Text('What happened?', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Wrap(spacing: 8, children: [
                _chip('LOST', 'Lost'),
                _chip('MISPLACED', 'Misplaced'),
                _chip('DAMAGED', 'Damaged'),
                _chip('MISSING_SHEETS', 'Missing sheets'),
              ]),
              const SizedBox(height: 12),
              const Text('Describe it (required)', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              TextField(controller: _description, maxLength: 500, maxLines: 3),
              if (_error.isNotEmpty) errorText(_error),
              const SizedBox(height: 8),
              FilledButton(onPressed: _busy ? null : _send, child: Text(_busy ? 'Sending…' : 'Send report')),
            ]),
          ),
        ),
      );
}
