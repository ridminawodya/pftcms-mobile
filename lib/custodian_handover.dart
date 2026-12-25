import 'package:flutter/material.dart';
import 'api.dart';
import 'barcode_input.dart';
import 'models.dart';
import 'ui.dart';

/// UC-06: the dual scan. Scan the officer's token, then the barcode on the physical file, then confirm.
class HandoverTab extends StatefulWidget {
  final CustodianDashboard? dashboard;
  final Future<void> Function() onRefresh;
  const HandoverTab({super.key, required this.dashboard, required this.onRefresh});
  @override
  State<HandoverTab> createState() => _HandoverTabState();
}

class _HandoverTabState extends State<HandoverTab> {
  final _token = TextEditingController();
  final _file = TextEditingController();
  ScanResult? _scan;
  HandoverResult? _done;
  String _error = '';
  bool _busy = false;

  @override
  void dispose() {
    _token.dispose();
    _file.dispose();
    super.dispose();
  }

  void _reset() {
    setState(() {
      _token.clear();
      _file.clear();
      _scan = null;
      _done = null;
      _error = '';
    });
  }

  /// Runs the check as soon as both scans are in.
  Future<void> _check() async {
    final t = _token.text.trim();
    final f = _file.text.trim();
    if (t.isEmpty || f.isEmpty) {
      setState(() { _scan = null; _error = ''; });
      return;
    }
    setState(() { _busy = true; _error = ''; });
    try {
      final r = await Api.instance.validateScan(t, f);
      if (mounted) setState(() { _scan = r; _busy = false; });
    } on ApiException catch (e) {
      if (mounted) setState(() { _error = e.message; _scan = null; _busy = false; });
    }
  }

  Future<void> _confirm() async {
    setState(() { _busy = true; _error = ''; });
    try {
      final r = await Api.instance.handover(_token.text.trim(), _file.text.trim());
      if (mounted) setState(() { _done = r; _busy = false; });
      await widget.onRefresh();
    } on ApiException catch (e) {
      if (mounted) setState(() { _error = e.message; _busy = false; });
    }
  }

  Widget _result() {
    final s = _scan;
    if (s == null) return const SizedBox.shrink();
    if (!s.valid) {
      return Box(
        color: kPaleRed,
        borderColor: kPaleRed,
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.cancel_outlined, color: kRed),
          const SizedBox(width: 10),
          Expanded(child: Text(s.reason, style: const TextStyle(color: kRed, fontWeight: FontWeight.w700))),
        ]),
      );
    }
    return Box(
      color: kPaleGreen,
      borderColor: kPaleGreen,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: const [
          Icon(Icons.check_circle_outline, color: kLeaf),
          SizedBox(width: 10),
          Text('Match. You may hand this file over.', style: TextStyle(color: kLeaf, fontWeight: FontWeight.w800)),
        ]),
        const SizedBox(height: 8),
        Text('${s.fileCode} · ${s.fileTitle}', style: const TextStyle(fontWeight: FontWeight.w700)),
        Text('For ${s.officerName} · ${s.loanDays} day${s.loanDays == 1 ? '' : 's'} (${s.requisitionCode})',
            style: const TextStyle(color: kMuted)),
        const SizedBox(height: 12),
        FilledButton(onPressed: _busy ? null : _confirm, child: Text(_busy ? 'Saving…' : 'Confirm handover')),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final awaiting = widget.dashboard?.awaiting ?? const <Pickup>[];
    final done = _done;
    return RefreshIndicator(
      onRefresh: widget.onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          if (done != null) ...[
            Box(
              color: kPaleGreen,
              borderColor: kPaleGreen,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Handover complete', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: kLeaf)),
                const SizedBox(height: 6),
                Text('${done.fileCode} · ${done.fileTitle}', style: const TextStyle(fontWeight: FontWeight.w700)),
                Text('Now with ${done.officerName}. Due back ${fmtDay(done.dueDate)}.'),
                const SizedBox(height: 12),
                FilledButton(onPressed: _reset, child: const Text('Next handover')),
              ]),
            ),
          ] else ...[
            const Text('Hand over a file', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            const Text('Scan the officer\'s token first, then the barcode on the file they brought.',
                style: TextStyle(color: kMuted)),
            const SizedBox(height: 16),
            BarcodeField(
              controller: _token,
              label: '1. Officer\'s token',
              hint: 'PFT-…',
              scanTitle: 'Scan the officer\'s token',
              onChanged: (_) => setState(() => _scan = null),
              onEntered: _check,
            ),
            const SizedBox(height: 14),
            BarcodeField(
              controller: _file,
              label: '2. File barcode',
              hint: 'e.g. LND-118',
              scanTitle: 'Scan the label on the file',
              onChanged: (_) => setState(() => _scan = null),
              onEntered: _check,
            ),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: _busy ? null : _check, child: Text(_busy && _scan == null ? 'Checking…' : 'Check match')),
            if (_error.isNotEmpty) errorText(_error),
            const SizedBox(height: 12),
            _result(),
          ],
          const Padding(
            padding: EdgeInsets.only(top: 20, bottom: 8),
            child: Text('Waiting to collect', style: TextStyle(color: kMuted, fontWeight: FontWeight.w600)),
          ),
          if (widget.dashboard != null && awaiting.isEmpty)
            const Text('No approved requests are waiting for pickup.', style: TextStyle(color: kMuted)),
          for (final p in awaiting)
            Box(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Text(p.fileCode, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  Text(p.requisitionCode, style: const TextStyle(color: kMuted, fontSize: 13)),
                ]),
                Text(p.fileTitle),
                const SizedBox(height: 2),
                Text('${p.officer} · ${p.loanDays} day${p.loanDays == 1 ? '' : 's'}',
                    style: const TextStyle(color: kMuted, fontSize: 13)),
                Text('Shelf: ${p.location}', style: const TextStyle(color: kMuted, fontSize: 13)),
                const SizedBox(height: 6),
                Text('Token valid for ${fmtWait(minutesUntil(p.tokenExpiry))}',
                    style: const TextStyle(fontSize: 12.5, color: kAmber, fontWeight: FontWeight.w600)),
              ]),
            ),
        ],
      ),
    );
  }
}
