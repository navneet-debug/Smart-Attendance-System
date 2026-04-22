import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';

import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:image/image.dart' as img;
import '../../../theme/app_theme.dart';
import 'package:attendance_app/services/face_service.dart'; // 🔥 IMPORTANT

class QRProcessingScreen extends StatefulWidget {
  final String lectureId;
  final String qrValue;

  const QRProcessingScreen({
    super.key,
    required this.lectureId,
    required this.qrValue,
  });

  @override
  State<QRProcessingScreen> createState() => _QRProcessingScreenState();
}

class _QRProcessingScreenState extends State<QRProcessingScreen> {
  String status = "Processing...";

  @override
  void initState() {
    super.initState();
    process();
  }

  /// 📸 Capture Image
  Future<(String?, String?)> captureImageWithPath() async {
    final picker = ImagePicker();

    final file = await picker.pickImage(
      source: ImageSource.camera,
      preferredCameraDevice: CameraDevice.front,
      imageQuality: 30,
    );

    if (file == null) return (null, null);

    String base64 = base64Encode(await File(file.path).readAsBytes());

    return (base64, file.path);
  }

  /// 🔥 FACE DETECTION (for safety)
  Future<bool> detectFace(String path) async {
    final detector = FaceDetector(options: FaceDetectorOptions());
    final inputImage = InputImage.fromFilePath(path);
    final faces = await detector.processImage(inputImage);
    await detector.close();
    return faces.isNotEmpty;
  }

  /// 🔥 EXTRACT FACE (REQUIRED FOR FACENET)
  Future<img.Image?> extractFace(String path) async {
    final detector = FaceDetector(options: FaceDetectorOptions());

    final inputImage = InputImage.fromFilePath(path);
    final faces = await detector.processImage(inputImage);

    if (faces.isEmpty) return null;

    final bytes = await File(path).readAsBytes();
    img.Image? original = img.decodeImage(bytes);

    final face = faces.first.boundingBox;

    img.Image cropped = img.copyCrop(
      original!,
      x: face.left.toInt(),
      y: face.top.toInt(),
      width: face.width.toInt(),
      height: face.height.toInt(),
    );

    return cropped;
  }

  /// 🚀 MAIN PROCESS
  Future<void> process() async {
    try {
      setState(() => status = "Validating QR...");

      List<String> parts = widget.qrValue.split("|");

      if (parts.length != 2) throw "Invalid QR";

      int qrTime = int.parse(parts[1]);
      int now = DateTime.now().millisecondsSinceEpoch ~/ 1000;

      if ((now - qrTime) > 120) throw "QR expired";

      /// 🔐 USER
      String uid = FirebaseAuth.instance.currentUser!.uid;

      /// 📸 SELFIE
      setState(() => status = "Opening camera...");

      final picker = ImagePicker();
      final file = await picker.pickImage(
        source: ImageSource.camera,
        preferredCameraDevice: CameraDevice.front,
        imageQuality: 30,
      );

      if (file == null) {
        throw "Selfie cancelled";
      }

      final imageBase64 = base64Encode(await File(file.path).readAsBytes());
      final path = file.path;

      /// 🔥 FACE DETECT
      setState(() => status = "Detecting face...");

      bool hasFace = await detectFace(path);

      if (!hasFace) {
        throw "No face detected";
      }

      /// 🔥 FACENET START
      setState(() => status = "Matching face...");

      print("Loading FaceService model...");
      FaceService faceService = FaceService();
      try {
        await faceService.loadModel().timeout(const Duration(seconds: 10));
        print("Model loaded OK");
      } catch (e) {
        print("Model load failed: $e");
        throw "Model load failed - try again";
      }

      /// extract face
      img.Image? face =
          await extractFace(path).timeout(const Duration(seconds: 5));

      if (face == null) {
        throw "Face not clear";
      }

      /// embedding
      List<double> selfieEmbedding = faceService.getEmbedding(face);

      /// get stored embedding
      final userDoc =
          await FirebaseFirestore.instance.collection('users').doc(uid).get();

      List stored = userDoc['embedding'];

      List<double> profileEmbedding =
          stored.map((e) => (e as num).toDouble()).toList();

      /// compare
      double distance = faceService.compare(selfieEmbedding, profileEmbedding);

      print("Distance: $distance");

      /// 🔥 THRESHOLD
      if (distance > 1.0) {
        throw "Face not matched ❌";
      }

      /// 💾 SAVE ATTENDANCE
      setState(() => status = "Saving attendance...");

      await FirebaseFirestore.instance.collection('attendance').add({
        'studentId': uid,
        'lectureId': widget.lectureId,
        'photoBase64': imageBase64,
        'markedAt': Timestamp.now(),
        'status': 'present',
      });

      setState(() => status = "✅ Attendance Marked");

      await Future.delayed(const Duration(seconds: 2));

      if (mounted) {
        Navigator.popUntil(context, ModalRoute.withName('/dashboard'));
      }
    } catch (e) {
      print("Process error: $e");
      setState(() => status = "❌ Error: ${e.toString()}");

      await Future.delayed(const Duration(seconds: 3));

      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    Color statusColor;
    IconData statusIcon;
    String title;

    if (status.contains('Processing') ||
        status.contains('Opening') ||
        status.contains('Detecting') ||
        status.contains('Matching')) {
      statusColor = AppTheme.primaryColor;
      statusIcon = Icons.hourglass_empty;
      title = 'Processing';
    } else if (status.contains('✅')) {
      statusColor = Colors.green;
      statusIcon = Icons.check_circle;
      title = 'Success';
    } else if (status.contains('❌')) {
      statusColor = Colors.red;
      statusIcon = Icons.error;
      title = 'Failed';
    } else {
      statusColor = Colors.orange;
      statusIcon = Icons.face;
      title = 'Face Verification';
    }

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: AppTheme.primaryGradient,
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Header
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    FaceFrame(color: statusColor, size: 200),
                    const SizedBox(height: 32),
                    Icon(
                      statusIcon,
                      size: 80,
                      color: statusColor,
                    ),
                    const SizedBox(height: 24),
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),

              // Status & Button
              Container(
                margin: const EdgeInsets.all(24),
                padding: const EdgeInsets.all(32),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: statusColor.withOpacity(0.2),
                      blurRadius: 30,
                      offset: const Offset(0, 15),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Text(
                      status,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 18,
                        color: statusColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 24),
                    if (status.contains('✅ Attendance Marked'))
                      GradientButton(
                        text: "Back to Dashboard",
                        icon: Icons.dashboard,
                        onPressed: () {
                          Navigator.pop(context);
                          Navigator.pop(context);
                        },
                      )
                    else
                      const SizedBox(
                        height: 56,
                        child: CircularProgressIndicator(),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
