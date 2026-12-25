import 'package:flutter/material.dart';
import 'api.dart';
import 'approver_home.dart';
import 'custodian_home.dart';
import 'home.dart';
import 'login.dart';
import 'models.dart';
import 'ui.dart';

void main() => runApp(const PftCmsApp());

class PftCmsApp extends StatelessWidget {
  const PftCmsApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'PFT-CMS',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: const AuthGate(),
      );
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});
  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  AppUser? _user;

  @override
  void initState() {
    super.initState();
    // A 401 anywhere means the sign-in has expired: go back to the login screen.
    Api.instance.onExpired = () {
      if (!mounted) return;
      Navigator.of(context).popUntil((r) => r.isFirst);
      setState(() => _user = null);
    };
  }

  void _logout() {
    Api.instance.signOut();
    setState(() => _user = null);
  }

  @override
  Widget build(BuildContext context) {
    final u = _user;
    if (u == null) return LoginScreen(onLogin: (x) => setState(() => _user = x));
    if (u.role == 'AUTHORIZED_APPROVER') return ApproverShell(user: u, onLogout: _logout);
    if (u.role == 'RECORD_ROOM_CUSTODIAN') return CustodianShell(user: u, onLogout: _logout);
    if (u.role != 'REQUESTING_OFFICER') {
      return Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('No access', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text('This app is for Requesting Officers, Authorized Approvers and Record Room Custodians. ${u.fullName} is signed in as a different role. Please use the web portal.',
                  style: const TextStyle(color: kMuted)),
              const SizedBox(height: 16),
              OutlinedButton(onPressed: _logout, child: const Text('Sign out')),
            ]),
          ),
        ),
      );
    }
    return HomeShell(user: u, onLogout: _logout);
  }
}
