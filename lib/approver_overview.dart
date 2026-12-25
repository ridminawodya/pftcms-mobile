import 'package:flutter/material.dart';
import 'models.dart';
import 'ui.dart';

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

/// The approver's home tab. Counts the approver can act on, and what they need to know to decide.
class OverviewTab extends StatelessWidget {
  final AppUser user;
  final Dashboard? dashboard;
  final Overview? overview;
  final int? decidableRequests; // pending requests that are NOT the approver's own
  final int ownRequests; // pending requests the approver raised themselves
  final Future<void> Function() onRefresh;
  final void Function(int tab) goTo;
  const OverviewTab({
    super.key,
    required this.user,
    required this.dashboard,
    required this.overview,
    required this.decidableRequests,
    required this.ownRequests,
    required this.onRefresh,
    required this.goTo,
  });

  Widget _tile(String label, String value, String hint,
          {VoidCallback? onTap, bool hot = false, bool bad = false}) =>
      Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Box(
            onTap: onTap,
            color: hot ? kLeaf : Colors.white,
            borderColor: hot ? kLeaf : kLine,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(value,
                  style: TextStyle(
                      fontSize: 28, fontWeight: FontWeight.w800, color: hot ? Colors.white : (bad ? kRed : kInk))),
              Text(label, style: TextStyle(fontSize: 13, color: hot ? Colors.white : kMuted)),
              if (hint.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(hint, style: TextStyle(fontSize: 11.5, color: hot ? Colors.white70 : kMuted)),
                ),
            ]),
          ),
        ),
      );

  Widget _banner(int waiting, int pendingExt) {
    final o = overview;
    final oldest = o?.oldestWaitingMinutes;
    final late = oldest != null && oldest >= 24 * 60;
    if (waiting == 0) {
      return Box(
        color: kPaleGreen,
        borderColor: kPaleGreen,
        child: Text(
          ownRequests > 0
              ? 'Nothing is waiting for your decision. $ownRequests of your own request${ownRequests == 1 ? ' is' : 's are'} waiting for another approver.'
              : 'You are all caught up. Nothing is waiting.',
          style: const TextStyle(fontWeight: FontWeight.w700, color: kLeaf),
        ),
      );
    }
    final bg = late ? kPaleRed : kPaleAmber;
    final fg = late ? kRed : const Color(0xFF6D4208);
    final parts = <String>[
      '$waiting item${waiting == 1 ? '' : 's'} waiting for your decision.',
      if (oldest != null) 'Longest wait: ${fmtWait(oldest)} (${o?.oldestWaitingCode ?? ''}).',
      if ((dashboard?.overdueExtensions ?? 0) > 0)
        '${dashboard!.overdueExtensions} extension${dashboard!.overdueExtensions == 1 ? '' : 's'} for files already overdue.',
      if (ownRequests > 0) '$ownRequests of your own needs another approver.',
    ];
    return Box(
      color: bg,
      borderColor: bg,
      onTap: () => goTo((decidableRequests ?? 0) > 0 || pendingExt == 0 ? 1 : 2),
      child: Text(parts.join(' '), style: TextStyle(fontWeight: FontWeight.w700, color: fg)),
    );
  }

  Widget _week(List<DayBucket> days) {
    var maxDay = 1;
    for (final d in days) {
      if (d.approved + d.rejected > maxDay) maxDay = d.approved + d.rejected;
    }
    return SizedBox(
      height: 120,
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        for (final d in days)
          Expanded(
            child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
              Text(d.approved + d.rejected == 0 ? '' : '${d.approved + d.rejected}',
                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              if (d.approved + d.rejected == 0)
                Container(height: 3, width: 18, color: kLine)
              else
                SizedBox(
                  width: 22,
                  height: 70.0 * (d.approved + d.rejected) / maxDay,
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(5)),
                    child: Column(children: [
                      if (d.rejected > 0) Expanded(flex: d.rejected, child: Container(color: kRed)),
                      if (d.approved > 0) Expanded(flex: d.approved, child: Container(color: kLeaf)),
                    ]),
                  ),
                ),
              const SizedBox(height: 4),
              Text(d.date == null ? '' : _weekdays[d.date!.weekday - 1],
                  style: const TextStyle(fontSize: 11, color: kMuted)),
            ]),
          ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final d = dashboard;
    final o = overview;
    final pendingExt = d?.pendingExtensions ?? 0;
    final decidable = decidableRequests;
    final waiting = (decidable ?? d?.pendingRequisitions ?? 0) + pendingExt;
    final loaded = d != null && decidable != null;

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Text('Hello, ${user.fullName}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
          Text(user.division == null ? 'Authorized Approver' : 'Authorized Approver · ${user.division}',
              style: const TextStyle(color: kMuted)),
          const SizedBox(height: 16),
          if (loaded) _banner(waiting, pendingExt),
          Row(children: [
            _tile('File requests', decidable?.toString() ?? '–',
                ownRequests > 0 ? 'to decide · $ownRequests yours' : 'to decide',
                hot: (decidable ?? 0) > 0, onTap: () => goTo(1)),
            _tile('Extensions', d == null ? '–' : '${d.pendingExtensions}',
                (d?.overdueExtensions ?? 0) > 0 ? '${d!.overdueExtensions} overdue' : 'to decide',
                bad: (d?.overdueExtensions ?? 0) > 0, onTap: () => goTo(2)),
          ]),
          Row(children: [
            _tile('Avg response', o?.avgResponseHours == null ? '–' : '${o!.avgResponseHours} h', 'last 30 days'),
            _tile('Approval rate', o?.approvalRatePercent == null ? '–' : '${o!.approvalRatePercent}%',
                o == null ? '' : '${o.approvedLast30} yes · ${o.rejectedLast30} no',
                onTap: () => goTo(3)),
          ]),
          if (o != null) ...[
            const Padding(
              padding: EdgeInsets.only(top: 12, bottom: 8),
              child: Text('Your decisions, last 7 days', style: TextStyle(color: kMuted, fontWeight: FontWeight.w600)),
            ),
            Box(child: _week(o.last7Days)),
            if (o.team.isNotEmpty) ...[
              const Padding(
                padding: EdgeInsets.only(top: 8, bottom: 8),
                child: Text('Your team', style: TextStyle(color: kMuted, fontWeight: FontWeight.w600)),
              ),
              for (final t in o.team)
                Box(
                  child: Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(t.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                        Text('${t.division ?? '—'} · ${t.filesHeld} file${t.filesHeld == 1 ? '' : 's'} held',
                            style: const TextStyle(color: kMuted, fontSize: 13)),
                      ]),
                    ),
                    if (t.overdueFiles > 0) Pill('${t.overdueFiles} overdue', bg: kPaleRed, fg: kRed),
                    if (t.overdueFiles > 0 && t.pendingRequests > 0) const SizedBox(width: 6),
                    if (t.pendingRequests > 0) Pill('${t.pendingRequests} pending', bg: kPaleAmber, fg: kAmber),
                  ]),
                ),
            ],
            if (o.teamLoans.isNotEmpty) ...[
              const Padding(
                padding: EdgeInsets.only(top: 8, bottom: 8),
                child: Text('Files out with your team',
                    style: TextStyle(color: kMuted, fontWeight: FontWeight.w600)),
              ),
              for (final l in o.teamLoans)
                Box(
                  child: Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('${l.fileCode} · ${l.fileTitle}',
                            style: const TextStyle(fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis),
                        Text('${l.officer} · due ${fmtDay(l.dueDate)}',
                            style: const TextStyle(color: kMuted, fontSize: 13)),
                        if (l.extensionPending)
                          const Padding(
                            padding: EdgeInsets.only(top: 4),
                            child: Pill('Extension asked', bg: kPaleAmber, fg: kAmber),
                          ),
                      ]),
                    ),
                    l.overdue
                        ? Pill('Overdue ${-l.daysLeft}d', bg: kPaleRed, fg: kRed)
                        : Pill(l.daysLeft == 0 ? 'Due today' : '${l.daysLeft}d left',
                            bg: l.daysLeft <= 2 ? kPaleAmber : kPaleGreen, fg: l.daysLeft <= 2 ? kAmber : kLeaf),
                  ]),
                ),
            ],
          ],
          const SizedBox(height: 4),
          const Text('Pull down to refresh. Numbers also update every 30 seconds.',
              style: TextStyle(color: kMuted, fontSize: 12.5)),
        ],
      ),
    );
  }
}
