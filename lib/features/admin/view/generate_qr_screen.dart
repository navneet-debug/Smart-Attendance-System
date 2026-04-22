import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

class GenerateQRScreen extends StatelessWidget {
  final String lectureId;

  const GenerateQRScreen({
    super.key,
    required this.lectureId,
  });

  @override
  Widget build(BuildContext context) {

    /// ⏱️ Generate timestamp (QR expiry control)
    final timestamp =
        DateTime.now().millisecondsSinceEpoch ~/ 1000;

    /// 🔐 QR Data format
    final qrData = "$lectureId|$timestamp";

    return Scaffold(
      appBar: AppBar(
        title: const Text("Generate QR"),
      ),

      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [

            const Text(
              "Scan this QR to mark attendance",
              style: TextStyle(fontSize: 16),
            ),

            const SizedBox(height: 20),

            /// 🧾 QR CODE
            QrImageView(
              data: qrData,
              size: 250,
            ),

            const SizedBox(height: 20),

            const Text(
              "QR valid for 2 minutes",
              style: TextStyle(color: Colors.red),
            ),

          ],
        ),
      ),
    );
  }
}