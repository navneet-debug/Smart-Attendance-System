import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../student/view/qr_processing_screen.dart';
import '../../../theme/app_theme.dart';

class QRScannerScreen extends StatefulWidget {
  final String lectureId;

  const QRScannerScreen({super.key, required this.lectureId});

  @override
  State<QRScannerScreen> createState() => _QRScannerScreenState();
}

class _QRScannerScreenState extends State<QRScannerScreen> {
  final MobileScannerController controller = MobileScannerController();
  bool isProcessing = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text("Scan Lecture QR"),
        backgroundColor: Colors.black54,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: controller,
            fit: BoxFit.cover,
            onDetect: (barcodeCapture) async {
              if (isProcessing) return;

              final barcode = barcodeCapture.barcodes.first;
              final value = barcode.rawValue;

              if (value == null) return;

              isProcessing = true;
              await controller.stop();

              if (mounted) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => QRProcessingScreen(
                      lectureId: widget.lectureId,
                      qrValue: value,
                    ),
                  ),
                ).then((_) async {
                  if (mounted) {
                    await controller.start();
                    isProcessing = false;
                  }
                });
              }
            },
          ),

          /// UI Overlay
          const QRScannerOverlay(),

          /// Instructions
          Positioned(
            top: 120,
            left: 0,
            right: 0,
            child: Column(
              children: [
                const Icon(
                  Icons.qr_code_2,
                  size: 64,
                  color: Colors.white,
                ),
                const SizedBox(height: 16),
                const Text(
                  "Scan lecture QR code",
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const Text(
                  "Position QR within frame",
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ),

          /// Back Button
          SafeArea(
            child: Align(
              alignment: Alignment.topLeft,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: FloatingActionButton(
                  mini: true,
                  backgroundColor: Colors.black54,
                  foregroundColor: Colors.white,
                  onPressed: () => Navigator.pop(context),
                  child: const Icon(Icons.arrow_back),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
