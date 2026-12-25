import 'dart:async';
import 'package:flutter/material.dart';
import 'api.dart';
import 'models.dart';
import 'token_screen.dart';
import 'ui.dart';

const _label = {'PENDING': 'Waiting for approval', 'APPROVED': 'Approved', 'REJECTED': 'Rejected', 'EXPIRED': 'Token expired'};

String _stateOf(OfficerRequest r) => r.collected ? 'Collected' : (_label[r.status] ?? r.status);

Pill _pillFor(OfficerRequest r) {
  if (r.canShowToken) return const Pill('Token ready', bg: kLeaf, fg: Colors.white);
  final text = _stateOf(r);
  switch (r.status) {
    case 'PENDING':
      return Pill(text, bg: const Color(0xFFF7EAD3), fg: kAmber);
    case 'REJECTED':
    case 'EXPIRED':
      return Pill(text, bg: const Color(0xFFF6DEDB), fg: kRed);
    default:
      return Pill(text, bg: const Color(0xFFE8ECE6), fg: kMuted);
  }
}

class RequestsScreen extends StatefulWidget {
  final AppUser user;
  final String notice;
  const RequestsScreen({super.key, required this.user, required this.notice});
  @override
  State<RequestsScreen> createState() => _RequestsScreenState();
}

class _RequestsScreenState extends State<RequestsScreen> with WidgetsBindingObserver {
  List<OfficerRequest>? _list;
  String _error = '';
  DateTime? _updated;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
    // Refresh by itself, so "Token ready" shows up soon after the approver decides.
    _timer = Timer.periodic(const Duration(seconds: 20), (_) => _load());
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _load();
  }

  Future<void> _load() async {
    try {
      final l = await Api.instance.myRequests();
      if (!mounted) return;
      setState(() { _list = l; _error = ''; _updated = DateTime.now(); });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _openToken(OfficerRequest r) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => TokenScreen(id: r.id)));
    _load();
  }

  Widget _group(String title, List<OfficerRequest> items) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 8),
        child: Text(title, style: const TextStyle(color: kMuted, fontWeight: FontWeight.w600)),
      ),
      for (final r in items) _RequestCard(r: r, onOpen: () => _openToken(r), onDetails: () => _showDetails(context, r)),
    ]);
  }

  Widget _stat(String label, int n, {bool hot = false}) => Expanded(
        child: Container(
          margin: const EdgeInsets.only(right: 8),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: hot ? kLeaf : Colors.white,
            border: Border.all(color: hot ? kLeaf : kLine),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(children: [
            Text('$n', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: hot ? Colors.white : kInk)),
            Text(label, style: TextStyle(fontSize: 12.5, color: hot ? Colors.white : kMuted)),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final list = _list;
    final ready = list?.where((r) => r.canShowToken).toList() ?? [];
    final waiting = list?.where((r) => r.status == 'PENDING').toList() ?? [];
    final past = list?.where((r) => !r.canShowToken && r.status != 'PENDING').toList() ?? [];
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          const Text('My requests', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          Text(widget.user.fullName, style: const TextStyle(color: kMuted, fontSize: 13)),
          const SizedBox(height: 12),
          if (list != null && list.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(children: [
                _stat('Ready', ready.length, hot: ready.isNotEmpty),
                _stat('Waiting', waiting.length),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: Colors.white, border: Border.all(color: kLine), borderRadius: BorderRadius.circular(12)),
                    child: Column(children: [
                      Text('${list.length}', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
                      const Text('Total', style: TextStyle(fontSize: 12.5, color: kMuted)),
                    ]),
                  ),
                ),
              ]),
            ),
          if (widget.notice.isNotEmpty)
            Box(color: const Color(0xFFE3EFE7), borderColor: const Color(0xFFE3EFE7),
                child: Text(widget.notice, style: const TextStyle(color: kLeaf, fontWeight: FontWeight.w600))),
          if (_error.isNotEmpty) errorText(_error),
          if (list == null && _error.isEmpty)
            for (var i = 0; i < 3; i++)
              Container(height: 96, margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(color: const Color(0xFFE6EBE4), borderRadius: BorderRadius.circular(12))),
          if (list != null && list.isEmpty)
            const Text('You have no requests yet. Tap “Request a file” below to start.', style: TextStyle(color: kMuted)),
          _group('Ready to collect', ready),
          _group('Waiting for approval', waiting),
          _group('Earlier requests', past),
          if (_updated != null)
            Center(
              child: TextButton(
                onPressed: _load,
                child: Text('Updated ${hhmm(_updated!)} · Refresh now', style: const TextStyle(color: kMuted, fontSize: 13)),
              ),
            ),
        ],
      ),
    );
  }
}

class _RequestCard extends StatelessWidget {
  final OfficerRequest r;
  final VoidCallback onOpen, onDetails;
  const _RequestCard({required this.r, required this.onOpen, required this.onDetails});
  @override
  Widget build(BuildContext context) => Box(
        borderColor: r.canShowToken ? kLeaf : kLine,
        borderWidth: r.canShowToken ? 2 : 1,
        onTap: r.canShowToken ? onOpen : onDetails,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text(r.fileCode, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            _pillFor(r),
          ]),
          const SizedBox(height: 2),
          Text(r.fileTitle),
          Text('${r.code} · ${r.loanDays} day loan', style: const TextStyle(color: kMuted, fontSize: 13)),
          if (r.status == 'REJECTED' && (r.remarks ?? '').isNotEmpty)
            Text('Reason: ${r.remarks}', style: const TextStyle(fontSize: 13)),
          const SizedBox(height: 6),
          r.canShowToken
              ? const Text('Show barcode', style: TextStyle(fontWeight: FontWeight.w700, color: kLeaf))
              : const Text('Details', style: TextStyle(fontSize: 13, color: kMuted, decoration: TextDecoration.underline)),
        ]),
      );
}

class _Step {
  final String title, sub;
  final bool done, bad;
  _Step(this.title, this.sub, {this.done = false, this.bad = false});
}

List<_Step> _stepsFor(OfficerRequest r) {
  final steps = <_Step>[_Step('Request sent', fmtWhen(r.submittedAt), done: true)];
  if (r.status == 'PENDING') {
    steps.add(_Step('Waiting for your approver', 'You will see the result here.'));
  } else if (r.status == 'REJECTED') {
    steps.add(_Step('Rejected', (r.remarks ?? '').isEmpty ? 'No reason given.' : r.remarks!, done: true, bad: true));
  } else {
    steps.add(_Step('Approved', r.remarks ?? '', done: true));
  }
  if (r.status == 'APPROVED' || r.status == 'EXPIRED') {
    if (r.collected) {
      steps.add(_Step('Collected', '', done: true));
    } else if (r.status == 'EXPIRED') {
      steps.add(_Step('Token expired', 'Expired ${fmtWhen(r.tokenExpiry)}. Raise a new request.', bad: true));
    } else {
      steps.add(_Step('Collect from the record room', 'Token valid until ${fmtWhen(r.tokenExpiry)}'));
    }
  }
  return steps;
}

void _showDetails(BuildContext context, OfficerRequest r) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
    builder: (ctx) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text(r.fileCode, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
            _pillFor(r),
          ]),
          const SizedBox(height: 6),
          Text(r.fileTitle),
          Text('${r.code} · ${r.loanDays} day loan', style: const TextStyle(color: kMuted, fontSize: 13)),
          const SizedBox(height: 16),
          Container(
            margin: const EdgeInsets.only(left: 8),
            padding: const EdgeInsets.only(left: 20),
            decoration: const BoxDecoration(border: Border(left: BorderSide(color: kLine, width: 3))),
            child: Column(children: [
              for (final s in _stepsFor(r))
                SizedBox(
                  width: double.infinity,
                  child: Stack(clipBehavior: Clip.none, children: [
                    Positioned(
                      left: -29, top: 3,
                      child: Container(
                        width: 14, height: 14,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: s.bad ? kRed : (s.done ? kLeaf : Colors.white),
                          border: Border.all(color: s.bad ? kRed : (s.done ? kLeaf : kLine), width: 3),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(s.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                        if (s.sub.isNotEmpty) Text(s.sub, style: const TextStyle(color: kMuted, fontSize: 13)),
                      ]),
                    ),
                  ]),
                ),
            ]),
          ),
          const SizedBox(height: 8),
          FilledButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Close')),
        ]),
      ),
    ),
  );
}
