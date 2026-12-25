import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'ui.dart';

/// True on a phone or tablet, where the camera can scan. On Windows or the web the person types or pastes instead.
bool get cameraScanSupported =>
    !kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);

/// Full-screen camera. Closes with the first barcode it reads.
class ScanPage extends StatefulWidget {
  final String title;
  const ScanPage({super.key, required this.title});
  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  final MobileScannerController _controller = MobileScannerController(
    formats: const [BarcodeFormat.code128, BarcodeFormat.qrCode],
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  bool _done = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_done) return;
    for (final b in capture.barcodes) {
      final v = b.rawValue;
      if (v != null && v.trim().isNotEmpty) {
        _done = true;
        Navigator.of(context).pop(v.trim());
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
          title: Text(widget.title, style: const TextStyle(fontSize: 17)),
          actions: [
            IconButton(
              tooltip: 'Torch',
              icon: const Icon(Icons.flashlight_on_outlined),
              onPressed: () => _controller.toggleTorch(),
            ),
          ],
        ),
        body: Stack(children: [
          MobileScanner(controller: _controller, onDetect: _onDetect),
          Center(
            child: Container(
              width: 300,
              height: 130,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white, width: 2),
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const Positioned(
            left: 16,
            right: 16,
            bottom: 32,
            child: Text(
              'Hold the barcode inside the frame. If the screen is dim, turn its brightness up.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white, fontSize: 14),
            ),
          ),
        ]),
      );
}

/// A text box for a barcode value. On a phone it has a camera button; a handheld scanner that "types"
/// the code and presses Enter works too, and so does typing or pasting.
class BarcodeField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final String scanTitle;
  final VoidCallback? onEntered; // called after a scan, or when Enter is pressed
  final ValueChanged<String>? onChanged;
  const BarcodeField({
    super.key,
    required this.controller,
    required this.label,
    required this.hint,
    required this.scanTitle,
    this.onEntered,
    this.onChanged,
  });

  Future<void> _scan(BuildContext context) async {
    final value = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => ScanPage(title: scanTitle)),
    );
    if (value != null) {
      controller.text = value;
      onChanged?.call(value);
      onEntered?.call();
    }
  }

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          autocorrect: false,
          enableSuggestions: false,
          textCapitalization: TextCapitalization.characters,
          textInputAction: TextInputAction.done,
          onChanged: onChanged,
          onSubmitted: (_) => onEntered?.call(),
          decoration: InputDecoration(
            hintText: hint,
            suffixIcon: cameraScanSupported
                ? IconButton(
                    tooltip: 'Scan with the camera',
                    icon: const Icon(Icons.qr_code_scanner, color: kLeaf),
                    onPressed: () => _scan(context),
                  )
                : null,
          ),
        ),
      ]);
}
