import 'dart:async';
import 'package:flutter/material.dart';
import 'account.dart';
import 'api.dart';
import 'approver_extensions.dart';
import 'approver_history.dart';
import 'approver_overview.dart';
import 'approver_requisitions.dart';
import 'models.dart';
import 'notifications.dart';
import 'ui.dart';

/// Shell for the Authorized Approver: five tabs, a notification bell, and live count badges.
class ApproverShell extends StatefulWidget {
  final AppUser user;
  final VoidCallback onLogout;
  const ApproverShell({super.key, required this.user, required this.onLogout});
  @override
  State<ApproverShell> createState() => _ApproverShellState();
}

class _ApproverShellState extends State<ApproverShell> {
  int _tab = 0;
  Dashboard? _dash;
  Overview? _overview;
  List<ApproverRequisition>? _reqs;
  Timer? _timer;
  // Bumped after every decision so the lists and tiles reload.
  int _refresh = 0;

  @override
  void initState() {
    super.initState();
    _loadAll();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => _loadAll());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// Loads the three things the home tab and the tab badges need. Each is independent, so one failing
  /// does not blank the others.
  Future<void> _loadAll() async {
    try {
      final d = await Api.instance.dashboard();
      if (mounted) setState(() => _dash = d);
    } catch (_) {}
    try {
      final o = await Api.instance.approverOverview();
      if (mounted) setState(() => _overview = o);
    } catch (_) {}
    try {
      final r = await Api.instance.approverRequisitions();
      if (mounted) setState(() => _reqs = r);
    } catch (_) {}
  }

  void _decided() {
    setState(() => _refresh++);
    _loadAll();
  }

  Widget _badge(int n, Widget icon) =>
      Badge(isLabelVisible: n > 0, label: Text('$n'), child: icon);

  @override
  Widget build(BuildContext context) {
    final d = _dash;
    // The badge counts only what this approver can decide (their own requests need another approver).
    final decidable = _reqs?.where((r) => !r.own).length ?? d?.pendingRequisitions ?? 0;
    final titles = ['Overview', 'Requests', 'Extensions', 'History', 'Account'];
    final Widget body = switch (_tab) {
      1 => RequisitionsTab(key: ValueKey('req$_refresh'), onDecided: _decided),
      2 => ExtensionsTab(key: ValueKey('ext$_refresh'), onDecided: _decided),
      3 => HistoryTab(key: ValueKey('his$_refresh')),
      4 => AccountScreen(user: widget.user, onLogout: widget.onLogout),
      _ => OverviewTab(
          key: ValueKey('ov$_refresh'),
          user: widget.user,
          dashboard: d,
          overview: _overview,
          decidableRequests: _reqs?.where((r) => !r.own).length,
          ownRequests: _reqs?.where((r) => r.own).length ?? 0,
          onRefresh: _loadAll,
          goTo: (i) => setState(() => _tab = i)),
    };
    return Scaffold(
      appBar: AppBar(
        backgroundColor: kPaper,
        scrolledUnderElevation: 0,
        title: Text(titles[_tab], style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        actions: const [NotificationBell()],
      ),
      body: SafeArea(child: body),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: [
          const NavigationDestination(
              icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: 'Overview'),
          NavigationDestination(
              icon: _badge(decidable, const Icon(Icons.inbox_outlined)),
              selectedIcon: _badge(decidable, const Icon(Icons.inbox)),
              label: 'Requests'),
          NavigationDestination(
              icon: _badge(d?.pendingExtensions ?? 0, const Icon(Icons.update_outlined)),
              selectedIcon: _badge(d?.pendingExtensions ?? 0, const Icon(Icons.update)),
              label: 'Extensions'),
          const NavigationDestination(icon: Icon(Icons.history), selectedIcon: Icon(Icons.history), label: 'History'),
          const NavigationDestination(
              icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Account'),
        ],
      ),
    );
  }
}
