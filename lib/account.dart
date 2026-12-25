import 'package:flutter/material.dart';
import 'models.dart';
import 'ui.dart';

String _roleLabel(String role) => switch (role) {
      'AUTHORIZED_APPROVER' => 'Authorized Approver',
      'RECORD_ROOM_CUSTODIAN' => 'Record Room Custodian',
      _ => 'Requesting Officer',
    };

String _initials(String name) =>
    name.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).take(2).map((w) => w[0].toUpperCase()).join();

class AccountScreen extends StatelessWidget {
  final AppUser user;
  final VoidCallback onLogout;
  const AccountScreen({super.key, required this.user, required this.onLogout});

  Widget _fact(String k, String v) => Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: kLine))),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(k, style: const TextStyle(color: kMuted)),
          Text(v, style: const TextStyle(fontWeight: FontWeight.w600)),
        ]),
      );

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(16), children: [
        const Text('Account', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        Box(
          child: Row(children: [
            CircleAvatar(
              radius: 26,
              backgroundColor: kLeaf,
              child: Text(_initials(user.fullName), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 18)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(user.fullName, style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(user.username, style: const TextStyle(color: kMuted, fontSize: 13)),
              ]),
            ),
          ]),
        ),
        _fact('Role', _roleLabel(user.role)),
        _fact('Division', user.division ?? 'Not set'),
        Padding(
          padding: const EdgeInsets.only(top: 20, bottom: 8),
          child: Text(switch (user.role) {
            'AUTHORIZED_APPROVER' => 'How approving works',
            'RECORD_ROOM_CUSTODIAN' => 'How handover works',
            _ => 'How collecting works',
          },
              style: const TextStyle(color: kMuted, fontWeight: FontWeight.w600)),
        ),
        if (user.role == 'RECORD_ROOM_CUSTODIAN')
          const Box(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('1. Scan the officer\'s token, then the barcode on the file they brought. The app checks the match.'),
              SizedBox(height: 6),
              Text('2. Confirm to hand it over. The file is recorded as Checked Out under the officer.'),
              SizedBox(height: 6),
              Text('3. On return, scan the file, choose its condition, and record it. Damage needs a short report.'),
            ]),
          )
        else if (user.role == 'AUTHORIZED_APPROVER')
          const Box(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('1. Open a request, check the applicant history, and add your remarks.'),
              SizedBox(height: 6),
              Text('2. Approve to send the officer a 4-hour barcode token, or reject with a reason.'),
              SizedBox(height: 6),
              Text('3. You can grant fewer loan days than requested, never more. You cannot decide your own request.'),
            ]),
          )
        else
          const Box(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('1. Request a file. Your approver reviews it.'),
              SizedBox(height: 6),
              Text('2. Once approved, a barcode appears under “Ready to collect”. It works for 4 hours.'),
              SizedBox(height: 6),
              Text('3. Show it to the Record Room Custodian, who scans it with the file.'),
            ]),
          ),
        const SizedBox(height: 4),
        OutlinedButton(onPressed: onLogout, child: const Text('Sign out')),
      ]);
}
