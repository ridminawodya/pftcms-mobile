import 'package:flutter/material.dart';
import 'api.dart';
import 'models.dart';
import 'ui.dart';

/// Everything this approver has decided, newest first.
class HistoryTab extends StatefulWidget {
  const HistoryTab({super.key});
  @override
  State<HistoryTab> createState() => _HistoryTabState();
}

class _HistoryTabState extends State<HistoryTab> {
  List<HistoryItem>? _list;
  String _error = '';
  String _filter = 'ALL';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final l = await Api.instance.approverHistory();
      if (mounted) setState(() { _list = l; _error = ''; });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final all = _list;
    final shown = all == null
        ? <HistoryItem>[]
        : all.where((h) => _filter == 'ALL' || h.result == _filter).toList();
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(spacing: 8, children: [
            for (final f in const ['ALL', 'APPROVED', 'REJECTED'])
              ChoiceChip(
                label: Text(f == 'ALL' ? 'All' : (f == 'APPROVED' ? 'Approved' : 'Rejected')),
                selected: _filter == f,
                onSelected: (_) => setState(() => _filter = f),
              ),
          ]),
          const SizedBox(height: 12),
          if (_error.isNotEmpty) errorText(_error),
          if (all == null && _error.isEmpty) const Text('Loading…', style: TextStyle(color: kMuted)),
          if (all != null && shown.isEmpty) const Text('Nothing here yet.', style: TextStyle(color: kMuted)),
          for (final h in shown)
            Box(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Text('${h.fileCode} · ${h.type}', style: const TextStyle(fontWeight: FontWeight.w700)),
                  statusPill(h.result),
                ]),
                const SizedBox(height: 2),
                Text('${h.code} · ${h.requestedBy}', style: const TextStyle(color: kMuted, fontSize: 13)),
                if ((h.change ?? '').isNotEmpty)
                  Text(h.change!, style: const TextStyle(fontSize: 13, color: kAmber, fontWeight: FontWeight.w600)),
                if ((h.remarks ?? '').isNotEmpty) Text('“${h.remarks}”', style: const TextStyle(fontSize: 13)),
                const SizedBox(height: 2),
                Text(fmtWhen(h.decidedAt), style: const TextStyle(color: kMuted, fontSize: 12.5)),
              ]),
            ),
        ],
      ),
    );
  }
}
