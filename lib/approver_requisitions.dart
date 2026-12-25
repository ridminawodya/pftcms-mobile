import 'package:flutter/material.dart';
import 'api.dart';
import 'models.dart';
import 'ui.dart';

/// Applicant history block, used by both the requisition and the extension review sheets.
class ApplicantPanel extends StatelessWidget {
  final ApplicantHistory h;
  const ApplicantPanel({super.key, required this.h});

  Widget _n(String label, int n, {bool bad = false}) => Expanded(
        child: Column(children: [
          Text('$n', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: bad && n > 0 ? kRed : kInk)),
          Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11.5, color: kMuted)),
        ]),
      );

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${h.name}${h.division == null ? '' : ' · ${h.division}'}', style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Row(children: [
          _n('Earlier\nrequests', h.previous),
          _n('Approved', h.approved),
          _n('Rejected', h.rejected),
          _n('Late\nreturns', h.lateReturns, bad: true),
          _n('Overdue\nnow', h.overdueNow, bad: true),
        ]),
        if (h.expired > 0)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text('${h.expired} approved token${h.expired == 1 ? '' : 's'} expired without the file being collected.',
                style: const TextStyle(fontSize: 12.5, color: kAmber)),
          ),
        if (h.holding.isNotEmpty) ...[
          const SizedBox(height: 10),
          const Text('Holding now', style: TextStyle(color: kMuted, fontWeight: FontWeight.w600)),
          for (final f in h.holding)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(children: [
                Expanded(child: Text('${f.fileCode} · ${f.fileTitle}', overflow: TextOverflow.ellipsis)),
                Text(f.overdue ? 'Overdue ${fmtDay(f.dueDate)}' : 'Due ${fmtDay(f.dueDate)}',
                    style: TextStyle(fontSize: 12.5, color: f.overdue ? kRed : kMuted, fontWeight: FontWeight.w600)),
              ]),
            ),
        ],
        if (h.recent.isNotEmpty) ...[
          const SizedBox(height: 10),
          const Text('Recent requests', style: TextStyle(color: kMuted, fontWeight: FontWeight.w600)),
          for (final r in h.recent)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(children: [
                Expanded(child: Text('${r.fileCode} · ${fmtDay(r.submittedAt)}', overflow: TextOverflow.ellipsis)),
                statusPill(r.status),
              ]),
            ),
        ],
      ]);
}

/// Pending file requests (FR-AA-01) with approve / reject (FR-AA-02).
class RequisitionsTab extends StatefulWidget {
  final VoidCallback onDecided;
  const RequisitionsTab({super.key, required this.onDecided});
  @override
  State<RequisitionsTab> createState() => _RequisitionsTabState();
}

class _RequisitionsTabState extends State<RequisitionsTab> {
  List<ApproverRequisition>? _list;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final l = await Api.instance.approverRequisitions();
      // Things you can decide come first, longest wait first. Your own requests go last.
      l.sort((a, b) {
        if (a.own != b.own) return a.own ? 1 : -1;
        final x = a.submittedAt, y = b.submittedAt;
        if (x == null || y == null) return 0;
        return x.compareTo(y);
      });
      if (mounted) setState(() { _list = l; _error = ''; });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _review(ApproverRequisition r) async {
    final msg = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (_) => ReviewRequisitionSheet(r: r),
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
          if (list == null && _error.isEmpty)
            for (var i = 0; i < 3; i++)
              Container(height: 110, margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(color: const Color(0xFFE6EBE4), borderRadius: BorderRadius.circular(12))),
          if (list != null && list.isEmpty)
            const Text('No file requests are waiting for you.', style: TextStyle(color: kMuted)),
          for (final r in list ?? <ApproverRequisition>[])
            Box(
              onTap: () => _review(r),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Text(r.fileCode, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  if (r.fileStatus == 'IN_AUDIT')
                    const Pill('Locked for audit', bg: kPaleRed, fg: kRed)
                  else if (r.own)
                    const Pill('Your own request', bg: kPaleAmber, fg: kAmber)
                  else
                    Text(r.code, style: const TextStyle(color: kMuted, fontSize: 13)),
                ]),
                Text(r.fileTitle),
                const SizedBox(height: 4),
                Text('${r.requestedBy}${r.division == null ? '' : ' · ${r.division}'}',
                    style: const TextStyle(color: kMuted, fontSize: 13)),
                Text('${r.loanDays} day${r.loanDays == 1 ? '' : 's'} · ${fmtWhen(r.submittedAt)}',
                    style: const TextStyle(color: kMuted, fontSize: 13)),
                const SizedBox(height: 6),
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  const Text('Review', style: TextStyle(fontWeight: FontWeight.w700, color: kLeaf)),
                  Row(children: [
                    const Text('Waiting ', style: TextStyle(color: kMuted, fontSize: 12.5)),
                    waitPill(minutesSince(r.submittedAt)),
                  ]),
                ]),
              ]),
            ),
        ],
      ),
    );
  }
}

class ReviewRequisitionSheet extends StatefulWidget {
  final ApproverRequisition r;
  const ReviewRequisitionSheet({super.key, required this.r});
  @override
  State<ReviewRequisitionSheet> createState() => _ReviewRequisitionSheetState();
}

class _ReviewRequisitionSheetState extends State<ReviewRequisitionSheet> {
  final _remarks = TextEditingController();
  ApplicantHistory? _history;
  String _historyError = '';
  String _error = '';
  bool _busy = false;
  late int _days = widget.r.loanDays;

  @override
  void initState() {
    super.initState();
    Api.instance.applicantHistory(widget.r.id).then((h) {
      if (mounted) setState(() => _history = h);
    }).catchError((Object e) {
      if (mounted) setState(() => _historyError = e is ApiException ? e.message : 'Could not load history.');
    });
  }

  @override
  void dispose() {
    _remarks.dispose();
    super.dispose();
  }

  Future<void> _decide(String decision) async {
    if (_remarks.text.trim().isEmpty) {
      setState(() => _error = 'Remarks are required.');
      return;
    }
    setState(() { _busy = true; _error = ''; });
    try {
      final res = await Api.instance.decideRequisition(widget.r.id, decision, _remarks.text.trim(),
          approvedDays: decision == 'APPROVE' && _days != widget.r.loanDays ? _days : null);
      if (mounted) Navigator.of(context).pop(res.message);
    } on ApiException catch (e) {
      if (mounted) setState(() { _error = e.message; _busy = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.r;
    final blocked = r.own;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text(r.fileCode, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
              Text(r.code, style: const TextStyle(color: kMuted)),
            ]),
            Text(r.fileTitle),
            const SizedBox(height: 4),
            Text('Shelf: ${r.location}', style: const TextStyle(color: kMuted, fontSize: 13)),
            const SizedBox(height: 12),
            const Text('Purpose', style: TextStyle(color: kMuted, fontWeight: FontWeight.w600)),
            Text(r.purpose),
            const SizedBox(height: 6),
            Text('Requested by ${r.requestedBy} for ${r.loanDays} day${r.loanDays == 1 ? '' : 's'}',
                style: const TextStyle(color: kMuted, fontSize: 13)),
            if (r.fileStatus == 'IN_AUDIT')
              Box(color: kPaleRed, borderColor: kPaleRed,
                  child: const Text('This file is locked for audit. It cannot be approved, but you can reject the request.',
                      style: TextStyle(color: kRed, fontWeight: FontWeight.w600))),
            if (blocked)
              Box(color: kPaleAmber, borderColor: kPaleAmber,
                  child: const Text('This is your own request. Another approver must decide it.',
                      style: TextStyle(color: kAmber, fontWeight: FontWeight.w600))),
            const Divider(height: 28),
            const Text('Applicant history', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            if (_history != null) ApplicantPanel(h: _history!),
            if (_history == null && _historyError.isEmpty) const Text('Loading…', style: TextStyle(color: kMuted)),
            if (_historyError.isNotEmpty) errorText(_historyError),
            if (!blocked) ...[
              const Divider(height: 28),
              if (r.loanDays > 1) ...[
                const Text('Loan period to grant', style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Row(children: [
                  SizedBox(width: 52, child: OutlinedButton(
                      onPressed: _days > 1 ? () => setState(() => _days--) : null, child: const Text('−'))),
                  Expanded(child: Center(child: Text('$_days day${_days == 1 ? '' : 's'}',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)))),
                  SizedBox(width: 52, child: OutlinedButton(
                      onPressed: _days < r.loanDays ? () => setState(() => _days++) : null, child: const Text('+'))),
                ]),
                Text('Requested ${r.loanDays}. You can grant fewer days, not more.',
                    style: const TextStyle(color: kMuted, fontSize: 12.5)),
                const SizedBox(height: 12),
              ],
              const Text('Remarks (required)', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              TextField(controller: _remarks, maxLength: 500, maxLines: 3),
              QuickRemarks(
                items: const [
                  'Approved for official use.',
                  'Approved for the period requested.',
                  'Purpose is not clear. Please resubmit with more detail.',
                  'File is not needed for this purpose.',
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
                    onPressed: (_busy || r.fileStatus != 'IN_RECORD_ROOM') ? null : () => _decide('APPROVE'),
                    child: Text(_busy ? 'Saving…' : 'Approve'),
                  ),
                ),
              ]),
            ] else
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: OutlinedButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Close')),
              ),
          ]),
        ),
      ),
    );
  }
}
