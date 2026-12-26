import 'package:flutter/material.dart';
import 'api.dart';
import 'models.dart';
import 'ui.dart';

/// Problem reports raised by officers (UC-16). The record room deals with them and closes them with a note.
class IssuesTab extends StatelessWidget {
  final List<IssueItem>? issues;
  final Future<void> Function() onRefresh;
  const IssuesTab({super.key, required this.issues, required this.onRefresh});

  Future<void> _resolve(BuildContext context, IssueItem i) async {
    final msg = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (_) => _ResolveSheet(issue: i),
    );
    if (msg != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      await onRefresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = issues;
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Problem reports', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
          Text(list == null ? 'Loading…' : '${list.length} open', style: const TextStyle(color: kMuted)),
          const SizedBox(height: 12),
          if (list != null && list.isEmpty)
            const Text('No open reports. Officers can report a lost, misplaced or damaged file from the app.',
                style: TextStyle(color: kMuted)),
          for (final i in list ?? <IssueItem>[])
            Box(
              onTap: () => _resolve(context, i),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Text(i.fileCode, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  Pill(issueLabel(i.issueType), bg: kPaleRed, fg: kRed),
                ]),
                Text(i.fileTitle),
                const SizedBox(height: 4),
                Text(i.description),
                const SizedBox(height: 4),
                Text('Reported by ${i.reportedBy} · ${fmtWhen(i.reportedAt)}',
                    style: const TextStyle(color: kMuted, fontSize: 13)),
                Text('Shelf: ${i.location}', style: const TextStyle(color: kMuted, fontSize: 13)),
                const SizedBox(height: 6),
                const Text('Close this report', style: TextStyle(fontWeight: FontWeight.w700, color: kLeaf)),
              ]),
            ),
        ],
      ),
    );
  }
}

class _ResolveSheet extends StatefulWidget {
  final IssueItem issue;
  const _ResolveSheet({required this.issue});
  @override
  State<_ResolveSheet> createState() => _ResolveSheetState();
}

class _ResolveSheetState extends State<_ResolveSheet> {
  final _note = TextEditingController();
  String _error = '';
  bool _busy = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_note.text.trim().length < 3) {
      setState(() => _error = 'Say how it was resolved.');
      return;
    }
    setState(() { _busy = true; _error = ''; });
    try {
      await Api.instance.resolveIssue(widget.issue.id, _note.text.trim());
      if (mounted) Navigator.of(context).pop('Report closed.');
    } on ApiException catch (e) {
      if (mounted) setState(() { _error = e.message; _busy = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final i = widget.issue;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${i.fileCode} · ${issueLabel(i.issueType)}',
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            Text(i.fileTitle),
            const SizedBox(height: 8),
            Text(i.description),
            Text('Reported by ${i.reportedBy}', style: const TextStyle(color: kMuted, fontSize: 13)),
            const SizedBox(height: 16),
            const Text('How was it resolved? (required)', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            TextField(controller: _note, maxLength: 500, maxLines: 3),
            QuickRemarks(
              items: const [
                'File found on the shelf.',
                'Checked against the records. No action needed.',
                'Replacement sheets made from the scanned copy.',
                'Escalated to the auditor.',
              ],
              onPick: (t) => setState(() {
                final cur = _note.text.trim();
                _note.text = cur.isEmpty ? t : '$cur $t';
              }),
            ),
            if (_error.isNotEmpty) errorText(_error),
            const SizedBox(height: 8),
            FilledButton(onPressed: _busy ? null : _save, child: Text(_busy ? 'Saving…' : 'Close report')),
          ]),
        ),
      ),
    );
  }
}
