import 'package:flutter/material.dart';
import 'account.dart';
import 'loans.dart';
import 'models.dart';
import 'notifications.dart';
import 'new_request.dart';
import 'requests.dart';

/// Bottom tab bar with the three main screens.
class HomeShell extends StatefulWidget {
  final AppUser user;
  final VoidCallback onLogout;
  const HomeShell({super.key, required this.user, required this.onLogout});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;
  String _notice = '';

  @override
  Widget build(BuildContext context) {
    final Widget body = switch (_tab) {
      1 => NewRequestScreen(onDone: (r) => setState(() {
            _notice = '${r.code} for ${r.fileCode} was sent to your approver.';
            _tab = 0;
          })),
      2 => const LoansScreen(),
      3 => AccountScreen(user: widget.user, onLogout: widget.onLogout),
      _ => RequestsScreen(user: widget.user, notice: _notice),
    };
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFFF3F5F1),
        scrolledUnderElevation: 0,
        toolbarHeight: 44,
        actions: const [NotificationBell()],
      ),
      body: SafeArea(child: body),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() { _tab = i; _notice = ''; }),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.list_alt_outlined), selectedIcon: Icon(Icons.list_alt), label: 'My requests'),
          NavigationDestination(icon: Icon(Icons.add_circle_outline), selectedIcon: Icon(Icons.add_circle), label: 'Request'),
          NavigationDestination(icon: Icon(Icons.folder_open_outlined), selectedIcon: Icon(Icons.folder_open), label: 'My loans'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Account'),
        ],
      ),
    );
  }
}
