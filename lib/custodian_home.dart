import 'dart:async';
import 'package:flutter/material.dart';
import 'account.dart';
import 'api.dart';
import 'custodian_handover.dart';
import 'custodian_issues.dart';
import 'custodian_loans.dart';
import 'custodian_return.dart';
import 'models.dart';
import 'notifications.dart';
import 'ui.dart';

/// Shell for the Record Room Custodian: handover, return, files out, account.
class CustodianShell extends StatefulWidget {
  final AppUser user;
  final VoidCallback onLogout;
  const CustodianShell({super.key, required this.user, required this.onLogout});
  @override
  State<CustodianShell> createState() => _CustodianShellState();
}

class _CustodianShellState extends State<CustodianShell> {
  int _tab = 0;
  CustodianDashboard? _dash;
  List<IssueItem>? _issues;
  String _error = '';
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => _load());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final d = await Api.instance.custodianDashboard();
      if (mounted) setState(() { _dash = d; _error = ''; });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
    try {
      final i = await Api.instance.custodianIssues();
      if (mounted) setState(() => _issues = i);
    } catch (_) {}
  }

  Widget _badge(int n, Widget icon) => Badge(isLabelVisible: n > 0, label: Text('$n'), child: icon);

  @override
  Widget build(BuildContext context) {
    final titles = ['Handover', 'Return', 'Files out', 'Reports', 'Account'];
    final d = _dash;
    final Widget body = switch (_tab) {
      1 => ReturnTab(onRefresh: _load),
      2 => OutNowTab(dashboard: d, onRefresh: _load),
      3 => IssuesTab(issues: _issues, onRefresh: _load),
      4 => AccountScreen(user: widget.user, onLogout: widget.onLogout),
      _ => HandoverTab(dashboard: d, onRefresh: _load),
    };
    return Scaffold(
      appBar: AppBar(
        backgroundColor: kPaper,
        scrolledUnderElevation: 0,
        title: Text(titles[_tab], style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        actions: const [NotificationBell()],
      ),
      body: SafeArea(
        child: Column(children: [
          if (_error.isNotEmpty) Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 0), child: errorText(_error)),
          Expanded(child: body),
        ]),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: [
          NavigationDestination(
              icon: _badge(d?.awaiting.length ?? 0, const Icon(Icons.qr_code_scanner_outlined)),
              selectedIcon: _badge(d?.awaiting.length ?? 0, const Icon(Icons.qr_code_scanner)),
              label: 'Handover'),
          const NavigationDestination(
              icon: Icon(Icons.assignment_return_outlined), selectedIcon: Icon(Icons.assignment_return), label: 'Return'),
          NavigationDestination(
              icon: _badge(d?.overdueCount ?? 0, const Icon(Icons.folder_open_outlined)),
              selectedIcon: _badge(d?.overdueCount ?? 0, const Icon(Icons.folder_open)),
              label: 'Files out'),
          NavigationDestination(
              icon: _badge(_issues?.length ?? 0, const Icon(Icons.report_problem_outlined)),
              selectedIcon: _badge(_issues?.length ?? 0, const Icon(Icons.report_problem)),
              label: 'Reports'),
          const NavigationDestination(
              icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Account'),
        ],
      ),
    );
  }
}
