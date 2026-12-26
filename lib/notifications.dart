import 'dart:async';
import 'package:flutter/material.dart';
import 'api.dart';
import 'models.dart';
import 'ui.dart';

/// Bell icon with an unread badge. Polls the server every 30 seconds.
class NotificationBell extends StatefulWidget {
  const NotificationBell({super.key});
  @override
  State<NotificationBell> createState() => _NotificationBellState();
}

class _NotificationBellState extends State<NotificationBell> {
  int _count = 0;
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
      final c = await Api.instance.unreadCount();
      if (mounted) setState(() => _count = c);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: 'Notifications',
        icon: Badge(
          isLabelVisible: _count > 0,
          label: Text(_count > 99 ? '99+' : '$_count'),
          child: const Icon(Icons.notifications_outlined),
        ),
        onPressed: () async {
          await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const NotificationsScreen()));
          _load();
        },
      );
}

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});
  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<NotificationItem>? _items;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final l = await Api.instance.notifications();
      if (mounted) setState(() { _items = l; _error = ''; });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _readAll() async {
    try {
      await Api.instance.markAllRead();
      await _load();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _open(NotificationItem n) async {
    if (n.read) return;
    try {
      await Api.instance.markRead(n.id);
      await _load();
    } catch (_) {}
  }

  IconData _icon(String kind) {
    if (kind.startsWith('TRANSFER')) return Icons.swap_horiz;
    if (kind.startsWith('FILE_ISSUE')) return Icons.report_problem_outlined;
    if (kind == 'FILE_HANDED_OVER') return Icons.swap_horiz;
    if (kind == 'FILE_RETURNED') return Icons.keyboard_return;
    if (kind == 'DAMAGE_REPORTED') return Icons.warning_amber_outlined;
    if (kind.contains('APPROVED')) return Icons.check_circle_outline;
    if (kind.contains('REJECTED')) return Icons.cancel_outlined;
    if (kind.contains('EXTENSION')) return Icons.update;
    return Icons.description_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: kPaper,
        scrolledUnderElevation: 0,
        title: const Text('Notifications', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        actions: [
          if (items != null && items.any((n) => !n.read))
            TextButton(onPressed: _readAll, child: const Text('Mark all read')),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            if (_error.isNotEmpty) errorText(_error),
            if (items == null && _error.isEmpty) const Text('Loading…', style: TextStyle(color: kMuted)),
            if (items != null && items.isEmpty) const Text('No notifications yet.', style: TextStyle(color: kMuted)),
            for (final n in items ?? <NotificationItem>[])
              Box(
                color: n.read ? Colors.white : kPaleGreen,
                borderColor: n.read ? kLine : kLeaf,
                onTap: () => _open(n),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(_icon(n.kind), color: kLeaf),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(n.title, style: TextStyle(fontWeight: n.read ? FontWeight.w600 : FontWeight.w800)),
                      const SizedBox(height: 2),
                      Text(n.message),
                      const SizedBox(height: 4),
                      Text(fmtWhen(n.sentAt), style: const TextStyle(color: kMuted, fontSize: 12.5)),
                    ]),
                  ),
                ]),
              ),
          ],
        ),
      ),
    );
  }
}
