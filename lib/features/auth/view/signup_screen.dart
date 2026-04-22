import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image/image.dart' as img;
import 'package:attendance_app/services/face_service.dart';
// contains extractFace

class SignupScreen extends StatefulWidget {
  final String? initialRole;

  const SignupScreen({super.key, this.initialRole});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final usernameController = TextEditingController();

  String selectedRole = "student";

  File? previewImage;
  String? imagePath;

  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    selectedRole = widget.initialRole ?? "student";

    // If the user is already authenticated, prefill email for convenience.
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser?.email != null) {
      emailController.text = currentUser!.email!;
    }
  }

  /// 📸 Capture Image
  Future<void> captureImage() async {
    final picker = ImagePicker();

    final pickedFile = await picker.pickImage(
      source: ImageSource.camera,
      preferredCameraDevice: CameraDevice.front,
      imageQuality: 40,
    );

    if (pickedFile == null) return;

    setState(() {
      previewImage = File(pickedFile.path);
      imagePath = pickedFile.path;
    });
  }

  /// 🚀 SIGNUP WITH FACENET
  Future<void> signup() async {
    final currentUser = FirebaseAuth.instance.currentUser;
    final isAuthenticated = currentUser != null;

    final email = emailController.text.trim();
    final password = passwordController.text.trim();

    if (imagePath == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Capture profile photo")),
      );
      return;
    }

    try {
      setState(() => isLoading = true);

      if (!isAuthenticated) {
        final username = usernameController.text.trim();
        if (username.isEmpty || email.isEmpty || password.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Enter username, email and password")),
          );
          return;
        }
      }

      // Ensure the user exists in Firebase Auth before writing their Firestore profile.
      final uid = isAuthenticated
          ? currentUser!.uid
          : (await FirebaseAuth.instance.createUserWithEmailAndPassword(
              email: email,
              password: password,
            ))
              .user!
              .uid;

      // FaceService must be disposed even if face extraction fails.
      final faceService = FaceService();
      try {
        await faceService.loadModel().catchError((e) {
          // This usually indicates an issue with the TensorFlow Lite binary/model packaging.
          throw 'Failed to load FaceNet model (tflite_flutter): $e';
        });

        final img.Image? face = await faceService.extractFace(imagePath!);
        if (face == null) {
          throw "No face detected. Try again";
        }

        // 🔥 GENERATE EMBEDDING
        final embedding = faceService.getEmbedding(face);

        // OPTIONAL: save base64 for admin view
        final base64Image = base64Encode(await File(imagePath!).readAsBytes());

        final username = usernameController.text.trim();

        /// 💾 SAVE/UPDATE IN FIRESTORE
        await FirebaseFirestore.instance.collection('users').doc(uid).set({
          'username': username,
          'email': isAuthenticated ? (currentUser!.email ?? email) : email,
          'role': selectedRole,
          'embedding': embedding,
          'profileImage': base64Image,
          'createdAt': Timestamp.now(),
        }, SetOptions(merge: true));
      } finally {
        faceService.dispose();
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Signup Successful")),
      );

      if (!mounted) return;
      if (Navigator.of(context).canPop()) {
        Navigator.pop(context);
      }
    } catch (e, st) {
      // Show the real error details in debug console so we can fix the root cause.
      // ignore: avoid_print
      print('Signup failed: $e');
      // ignore: avoid_print
      print(st);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Signup")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: SingleChildScrollView(
          child: Column(
            children: [
              /// 👤 USERNAME
              TextField(
                controller: usernameController,
                decoration: const InputDecoration(
                  labelText: "Username",
                  prefixIcon: Icon(Icons.person),
                ),
              ),
              const SizedBox(height: 10),

              /// 📧 EMAIL
              TextField(
                controller: emailController,
                decoration: const InputDecoration(
                  labelText: "Email",
                  prefixIcon: Icon(Icons.email),
                ),
              ),

              const SizedBox(height: 10),

              /// 🔒 PASSWORD
              TextField(
                controller: passwordController,
                obscureText: true,
                decoration: const InputDecoration(labelText: "Password"),
              ),

              const SizedBox(height: 20),

              /// 🎯 ROLE
              DropdownButtonFormField<String>(
                value: selectedRole,
                items: const [
                  DropdownMenuItem(value: "student", child: Text("Student")),
                  DropdownMenuItem(value: "teacher", child: Text("Teacher")),
                  DropdownMenuItem(value: "hod", child: Text("HOD")),
                ],
                onChanged: (value) {
                  setState(() => selectedRole = value!);
                },
                decoration: const InputDecoration(
                  labelText: "Select Role",
                ),
              ),

              const SizedBox(height: 20),

              /// 📸 IMAGE PREVIEW
              if (previewImage != null)
                CircleAvatar(
                  radius: 50,
                  backgroundImage: FileImage(previewImage!),
                ),

              const SizedBox(height: 10),

              /// 📸 BUTTON
              ElevatedButton(
                onPressed: captureImage,
                child: const Text("Capture Profile Photo"),
              ),

              const SizedBox(height: 20),

              /// 🚀 SIGNUP
              isLoading
                  ? const CircularProgressIndicator()
                  : ElevatedButton(
                      onPressed: signup,
                      child: const Text("Signup"),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}
