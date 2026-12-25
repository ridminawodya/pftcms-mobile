import 'package:flutter/material.dart';
import 'api.dart';
import 'models.dart';
import 'ui.dart';

/// Officer: files held right now, with a button to ask for a time extension (UC-13).
class LoansScreen extends StatefulWidget {
  const LoansScreen({super.key});
  @override
  State<LoansScreen> createState() => _LoansScreenState();
}

class _LoansScreenState extends State<LoansScreen> {
  List<ActiveLoan>? _loans;
  List<OfficerExtension> _exts = [];
  String _error = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final l = await Api.instance.myLoans();
      final e = await Api.instance.myExtensions();
      if (mounted) setState(() { _loans = l; _exts = e; _error = ''; });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _ask(ActiveLoan loan) async {
    final msg = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (_) => _ExtensionSheet(loan: loan),
    );
    if (msg != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final loans = _loans;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          const Text('My loans', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          if (_error.isNotEmpty) errorText(_error),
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
                const SizedBox(height: 10),
                l.extensionStatus == 'PENDING'
                    ? const Pill('Extension waiting for approval', bg: kPaleAmber, fg: kAmber)
                    : OutlinedButton(onPressed: () => _ask(l), child: const Text('Request more time')),
              ]),
            ),
          if (_exts.isNotEmpty) ...[
            const Padding(
              padding: EdgeInsets.only(top: 12, bottom: 8),
              child: Text('Extension requests', style: TextStyle(color: kMuted, fontWeight: FontWeight.w600)),
            ),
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
        ],
      ),
    );
  }
}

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
