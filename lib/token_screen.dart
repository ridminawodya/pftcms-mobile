import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'api.dart';
import 'models.dart';
import 'ui.dart';

String _remaining(Duration d) {
  final s = d.inSeconds < 0 ? 0 : d.inSeconds;
  String p(int n) => n.toString().padLeft(2, '0');
  return '${s ~/ 3600}:${p((s % 3600) ~/ 60)}:${p(s % 60)}';
}

class TokenScreen extends StatefulWidget {
  final int id;
  const TokenScreen({super.key, required this.id});
  @override
  State<TokenScreen> createState() => _TokenScreenState();
}

class _TokenScreenState extends State<TokenScreen> {
  TokenData? _data;
  Uint8List? _png;
  String _error = '';
  bool _copied = false;
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _load();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
    // Keep the screen awake while the barcode is on show, so the custodian can scan it.
    WakelockPlus.enable().catchError((_) {});
  }

  @override
  void dispose() {
    _tick?.cancel();
    WakelockPlus.disable().catchError((_) {});
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final d = await Api.instance.token(widget.id);
      final i = d.barcodeImage.indexOf(',');
      final bytes = base64Decode(i >= 0 ? d.barcodeImage.substring(i + 1) : d.barcodeImage);
      if (mounted) setState(() { _data = d; _png = bytes; });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not show the barcode.');
    }
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: _data!.token));
    setState(() => _copied = true);
    Future.delayed(const Duration(seconds: 2), () { if (mounted) setState(() => _copied = false); });
  }

  @override
  Widget build(BuildContext context) {
    final d = _data;
    final left = d == null ? Duration.zero : d.expiresAt.difference(DateTime.now());
    final expired = d != null && left.inSeconds <= 0;
    final color = left.inMinutes < 5 ? kRed : (left.inMinutes < 30 ? kAmber : kInk);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: kPaper,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back), tooltip: 'My requests', onPressed: () => Navigator.of(context).pop()),
        title: const Text('My requests', style: TextStyle(fontSize: 16)),
      ),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(16), children: [
          if (_error.isNotEmpty) errorText(_error),
          if (d == null && _error.isEmpty) const Text('Loading your token…', style: TextStyle(color: kMuted)),
          if (d != null) ...[
            Text(d.fileCode, textAlign: TextAlign.center, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
            Text(d.fileTitle, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            if (expired)
              const Box(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('This token has expired.', style: TextStyle(fontWeight: FontWeight.w700)),
                SizedBox(height: 6),
                Text('Raise a new request to collect this file.'),
              ]))
            else ...[
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: const Color(0xFFF7EAD3), borderRadius: BorderRadius.circular(10)),
                child: const Text('Turn your screen brightness up, then show this barcode to the custodian.',
                    style: TextStyle(color: Color(0xFF6D4208), fontSize: 14)),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
                decoration: BoxDecoration(color: Colors.white, border: Border.all(color: kLine), borderRadius: BorderRadius.circular(12)),
                child: _png == null
                    ? const SizedBox(height: 90)
                    : Image.memory(_png!, width: double.infinity, fit: BoxFit.fitWidth, filterQuality: FilterQuality.none,
                        semanticLabel: 'Pickup barcode for ${d.fileCode}'),
              ),
              const SizedBox(height: 8),
              Text(d.token, textAlign: TextAlign.center,
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 13, color: kMuted)),
              const SizedBox(height: 8),
              OutlinedButton(onPressed: _copy, child: Text(_copied ? 'Copied' : 'Copy token text')),
              const SizedBox(height: 12),
              Text(_remaining(left), textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 42, fontWeight: FontWeight.w700, color: color,
                      fontFeatures: const [FontFeature.tabularFigures()])),
              Text('Time left to collect. You can keep this file for ${d.loanDays} days once you have it.',
                  textAlign: TextAlign.center, style: const TextStyle(color: kMuted, fontSize: 13)),
            ],
          ],
        ]),
      ),
    );
  }
}
