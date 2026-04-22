import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../attendance/view/qr_scanner_screen.dart';
import '../../auth/view/login_screen.dart';
import '../../../theme/app_theme.dart';
import 'attendance_history_screen.dart';

class StudentDashboard extends StatefulWidget {
  const StudentDashboard({super.key});

  @override
  State<StudentDashboard> createState() => _StudentDashboardState();
}

class _StudentDashboardState extends State<StudentDashboard> {
  Future<void> _logout(BuildContext context) async {
    await FirebaseAuth.instance.signOut();

    if (!context.mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const LoginScreen()),
      (route) => false,
    );
  }

  /// ✅ Safe expiry conversion
  DateTime getExpiryDate(dynamic expiryField) {
    try {
      if (expiryField is Timestamp) {
        return expiryField.toDate();
      } else {
        return DateTime.parse(expiryField.toString());
      }
    } catch (e) {
      return DateTime.now();
    }
  }

  bool isLectureExpired(dynamic expiryField) {
    return DateTime.now().isAfter(getExpiryDate(expiryField));
  }

  String getRemainingTime(dynamic expiryField) {
    final expiry = getExpiryDate(expiryField);
    final diff = expiry.difference(DateTime.now());

    if (diff.isNegative) return "Expired";

    int min = diff.inMinutes;
    int sec = diff.inSeconds % 60;

    return "$min min $sec sec left";
  }

  @override
  Widget build(BuildContext context) {
    final studentId = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Dashboard"),
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const AttendanceHistoryScreen(),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => _logout(context),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            /// 👋 Welcome Header
            StreamBuilder<DocumentSnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .doc(studentId)
                  .snapshots(),
              builder: (context, snapshot) {
                String studentName = 'Student';
                if (snapshot.hasData && snapshot.data!.exists) {
                  final data = snapshot.data!.data() as Map<String, dynamic>?;
                  studentName = data?['username'] ??
                      data?['displayName'] ??
                      data?['name'] ??
                      'Student';
                }

                return Container(
                  width: double.infinity,
                  margin: const EdgeInsets.all(16),
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: AppTheme.primaryGradient,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.primaryColor.withOpacity(0.3),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.account_circle,
                        size: 64,
                        color: Colors.white,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Welcome back,',
                        style: TextStyle(
                          fontSize: 20,
                          color: Colors.white70,
                        ),
                      ),
                      Text(
                        studentName,
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),

            /// 📊 ATTENDANCE SUMMARY - Reactive
            StreamBuilder<int>(
              stream: FirebaseFirestore.instance
                  .collection('attendance')
                  .where('studentId', isEqualTo: studentId)
                  .snapshots()
                  .map((snapshot) => snapshot.docs.length),
              initialData: 0,
              builder: (context, attendedSnapshot) {
                return StreamBuilder<int>(
                  stream: FirebaseFirestore.instance
                      .collection('lectures')
                      .snapshots()
                      .map((snapshot) => snapshot.docs.length),
                  initialData: 0,
                  builder: (context, lecturesSnapshot) {
                    final attended = attendedSnapshot.data ?? 0;
                    final total = lecturesSnapshot.data ?? 0;

                    double percentage =
                        total > 0 ? (attended / total) * 100 : 0;

                    Color statusColor =
                        percentage >= 75 ? Colors.green : Colors.red;

                    return Card(
                      margin: const EdgeInsets.all(12),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Attendance Summary",
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                            const SizedBox(height: 10),
                            Text("Total Lectures: $total"),
                            Text("Attended: $attended"),
                            const SizedBox(height: 10),
                            LinearProgressIndicator(
                              value: percentage / 100,
                              color: statusColor,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              "Attendance: ${percentage.toStringAsFixed(1)}%",
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: statusColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),

            /// 📚 LECTURE LIST
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('lectures')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Padding(
                    padding: EdgeInsets.all(20),
                    child: CircularProgressIndicator(),
                  );
                }

                final docs = snapshot.data!.docs;

                return ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final data = docs[index].data() as Map<String, dynamic>;

                    final lectureId = docs[index].id;

                    final classroom = data['classroomName'] ?? "No Classroom";
                    final subject = data['subject'] ?? "No Subject";
                    final date = data['date'] ?? "";
                    final startTime = data['startTime'] ?? "";
                    final endTime = data['endTime'] ?? "";

                    final expiryField = data['expiryTime'];

                    bool expired = isLectureExpired(expiryField);

                    return Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            /// SUBJECT + STATUS
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  subject,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                expired
                                    ? const Icon(Icons.lock, color: Colors.red)
                                    : const Icon(
                                        Icons.qr_code,
                                        color: Colors.green,
                                      ),
                              ],
                            ),

                            const SizedBox(height: 6),

                            /// CLASSROOM
                            Text("Classroom: $classroom"),

                            const SizedBox(height: 4),

                            /// DATE
                            Row(
                              children: [
                                const Icon(
                                  Icons.calendar_today,
                                  size: 16,
                                  color: Colors.grey,
                                ),
                                const SizedBox(width: 4),
                                Text(date),
                              ],
                            ),

                            const SizedBox(height: 4),

                            /// TIME
                            Row(
                              children: [
                                const Icon(
                                  Icons.access_time,
                                  size: 16,
                                  color: Colors.grey,
                                ),
                                const SizedBox(width: 4),
                                Text("$startTime to $endTime"),
                              ],
                            ),

                            const SizedBox(height: 6),

                            /// COUNTDOWN
                            Text(
                              getRemainingTime(expiryField),
                              style: TextStyle(
                                color: expired ? Colors.red : Colors.green,
                                fontWeight: FontWeight.bold,
                              ),
                            ),

                            const SizedBox(height: 8),

                            /// BUTTON
                            GradientButton(
                              text: "Mark Attendance",
                              icon: Icons.qr_code_scanner,
                              onPressed: () {
                                if (expired) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text("Lecture expired"),
                                      backgroundColor: Colors.red,
                                    ),
                                  );
                                  return;
                                }

                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        QRScannerScreen(lectureId: lectureId),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
