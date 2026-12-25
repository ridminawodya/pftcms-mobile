import 'dart:async';
import 'package:flutter/material.dart';
import 'api.dart';
import 'models.dart';
import 'ui.dart';

class NewRequestScreen extends StatefulWidget {
  final void Function(OfficerRequest) onDone;
  const NewRequestScreen({super.key, required this.onDone});
  @override
  State<NewRequestScreen> createState() => _NewRequestScreenState();
}

class _NewRequestScreenState extends State<NewRequestScreen> {
  final _purpose = TextEditingController();
  final _days = TextEditingController(text: '3');
  List<FileItem>? _results;
  FileItem? _picked;
  String _error = '';
  bool _busy = false;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _search('');
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _purpose.dispose();
    _days.dispose();
    super.dispose();
  }

  Future<void> _search(String q) async {
    try {
      final r = await Api.instance.files(q);
      if (mounted) setState(() { _results = r; _error = ''; });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  int get _n => int.tryParse(_days.text) ?? 1;
  void _setDays(int n) => setState(() => _days.text = '${n < 1 ? 1 : (n > 90 ? 90 : n)}');

  Future<void> _submit() async {
    if (_purpose.text.trim().isEmpty) {
      setState(() => _error = 'Say why you need the file.');
      return;
    }
    setState(() { _busy = true; _error = ''; });
    try {
      final r = await Api.instance.createRequest(_picked!.id, _purpose.text.trim(), _n);
      widget.onDone(r);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final f = _picked;
    if (f != null) {
      return ListView(padding: const EdgeInsets.all(16), children: [
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton(
            onPressed: () => setState(() { _picked = null; _error = ''; }),
            child: const Text('← Choose a different file'),
          ),
        ),
        const SizedBox(height: 8),
        Text(f.fileCode, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
        Text(f.title),
        Text('${f.division} · ${f.location}', style: const TextStyle(color: kMuted, fontSize: 13)),
        const SizedBox(height: 16),
        const Text('Why do you need this file?', style: TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 4),
        TextField(controller: _purpose, maxLength: 300, maxLines: 4),
        const SizedBox(height: 8),
        const Text('How many days do you need it?', style: TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        Row(children: [
          SizedBox(width: 56, child: OutlinedButton(onPressed: () => _setDays(_n - 1), child: const Text('−', style: TextStyle(fontSize: 22)))),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _days,
              textAlign: TextAlign.center,
              keyboardType: TextInputType.number,
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
              onTapOutside: (_) => _setDays(_n),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(width: 56, child: OutlinedButton(onPressed: () => _setDays(_n + 1), child: const Text('+', style: TextStyle(fontSize: 22)))),
        ]),
        const SizedBox(height: 6),
        const Text('Between 1 and 90 days. Your approver may grant fewer.', style: TextStyle(color: kMuted, fontSize: 13)),
        if (_error.isNotEmpty) errorText(_error),
        const SizedBox(height: 14),
        FilledButton(onPressed: _busy ? null : _submit, child: Text(_busy ? 'Sending…' : 'Send request')),
      ]);
    }

    final results = _results;
    return ListView(padding: const EdgeInsets.all(16), children: [
      const Text('Request a file', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
      const SizedBox(height: 12),
      const Text('Search files on the shelf', style: TextStyle(fontWeight: FontWeight.w600)),
      const SizedBox(height: 4),
      TextField(
        decoration: const InputDecoration(hintText: 'Code, title or division'),
        onChanged: (q) {
          _debounce?.cancel();
          _debounce = Timer(const Duration(milliseconds: 300), () => _search(q));
        },
      ),
      const SizedBox(height: 12),
      if (_error.isNotEmpty) errorText(_error),
      if (results == null && _error.isEmpty) const Text('Loading…', style: TextStyle(color: kMuted)),
      if (results != null && results.isEmpty)
        const Text('No available files match your search. Files that are checked out or in audit are not listed.',
            style: TextStyle(color: kMuted)),
      for (final r in results ?? <FileItem>[])
        Box(
          borderColor: kLeaf,
          borderWidth: 2,
          onTap: () => setState(() { _picked = r; _error = ''; }),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(r.fileCode, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            Text(r.title),
            Text('${r.division} · ${r.location}', style: const TextStyle(color: kMuted, fontSize: 13)),
          ]),
        ),
    ]);
  }
}
