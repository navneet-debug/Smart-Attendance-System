import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'theme/app_theme.dart';
import 'features/auth/view/login_screen.dart';
import 'features/student/view/student_dashboard.dart';
import 'features/admin/view/admin_dashboard.dart';
import 'core/services/role_service.dart';

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      debugShowCheckedModeBanner: false,
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }

          if (!snapshot.hasData) {
            return const LoginScreen(); // First page login
          }

          // Logged in → dashboard
          return FutureBuilder<String?>(
            future: RoleService.getUserRole(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                );
              }
              final role = snapshot.data;
              if (role == 'admin' ||
                  role == 'hod' ||
                  role == 'teacher' ||
                  role == 'superAdmin') {
                return const AdminDashboard();
              }
              return const StudentDashboard();
            },
          );
        },
      ),
    );
  }
}
