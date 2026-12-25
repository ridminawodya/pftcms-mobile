import 'package:flutter/material.dart';
import 'models.dart';
import 'ui.dart';

/// Every file that is out right now, overdue ones first.
class OutNowTab extends StatelessWidget {
  final CustodianDashboard? dashboard;
  final Future<void> Function() onRefresh;
  const OutNowTab({super.key, required this.dashboard, required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    final d = dashboard;
    final loans = [...?d?.out]..sort((a, b) {
        if (a.overdue != b.overdue) return a.overdue ? -1 : 1;
        final x = a.dueDate, y = b.dueDate;
        if (x == null || y == null) return 0;
        return x.compareTo(y);
      });
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Files out', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
          Text(d == null ? 'Loading…' : '${loans.length} out · ${d.overdueCount} overdue',
              style: const TextStyle(color: kMuted)),
          const SizedBox(height: 12),
          if (d != null && loans.isEmpty)
            const Text('No files are out right now.', style: TextStyle(color: kMuted)),
          for (final l in loans)
            Box(
              borderColor: l.overdue ? kRed : kLine,
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${l.fileCode} · ${l.fileTitle}',
                        style: const TextStyle(fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis),
                    Text('${l.holder}${l.division == null ? '' : ' · ${l.division}'}',
                        style: const TextStyle(color: kMuted, fontSize: 13)),
                    Text('Due ${fmtDay(l.dueDate)}', style: const TextStyle(color: kMuted, fontSize: 13)),
                  ]),
                ),
                l.overdue
                    ? Pill('Overdue ${l.daysLate}d', bg: kPaleRed, fg: kRed)
                    : const Pill('Out', bg: kPaleGreen, fg: kLeaf),
              ]),
            ),
        ],
      ),
    );
  }
}
