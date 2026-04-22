import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fl_chart/fl_chart.dart';

import '../../lecture/model/lecture_model.dart';
import '../../auth/view/login_screen.dart';
import 'add_lecture_screen.dart';
import 'attendance_list_screen.dart';
import 'attendance_report_screen.dart';
import 'user_management_screen.dart';
import 'edit_lecture_screen.dart';
import 'defaulter_list_screen.dart';
import 'department_report_screen.dart';

import '../utils/export_attendance.dart';
import '../utils/export_all_attendance.dart';
import 'generate_qr_screen.dart';

class AdminDashboard extends StatelessWidget {
  const AdminDashboard({super.key});

  Future<String?> _getUserRole() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return null;

    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();

    if (!doc.exists) return null;

    final data = doc.data() as Map<String, dynamic>?;
    return data?['role'];
  }

  Future<void> _logout(BuildContext context) async {
    await FirebaseAuth.instance.signOut();

    if (!context.mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (context) => const LoginScreen(),
      ),
      (route) => false,
    );
  }

  /// Count students below 75%
  Future<int> fetchDefaulterCount() async {
    final lecturesSnapshot =
        await FirebaseFirestore.instance.collection('lectures').get();

    final attendanceSnapshot =
        await FirebaseFirestore.instance.collection('attendance').get();

    int totalLectures = lecturesSnapshot.docs.length;

    Map<String, int> presentCount = {};

    for (var doc in attendanceSnapshot.docs) {
      final data = doc.data() as Map<String, dynamic>;
      final student = data['studentId'];

      presentCount[student] = (presentCount[student] ?? 0) + 1;
    }

    int defaulters = 0;

    presentCount.forEach((student, present) {
      double percent = totalLectures == 0 ? 0 : (present / totalLectures) * 100;

      if (percent < 75) {
        defaulters++;
      }
    });

    return defaulters;
  }

  Future<void> batchDeleteCollection(String collectionPath) async {
    final collection = FirebaseFirestore.instance.collection(collectionPath);
    final snapshot = await collection.limit(500).get(); // Batch limit
    if (snapshot.docs.isEmpty) return;

    final batch = FirebaseFirestore.instance.batch();
    for (var doc in snapshot.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();

    // Recursive if more docs
    if (snapshot.docs.length == 500) {
      await batchDeleteCollection(collectionPath);
    }
  }

  Future<void> deleteNonAdminUsers() async {
    final usersSnapshot =
        await FirebaseFirestore.instance.collection('users').get();
    final batch = FirebaseFirestore.instance.batch();
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;

    for (var doc in usersSnapshot.docs) {
      final data = doc.data();
      final role = data['role'] as String?;
      if (role != 'hod' &&
          role != 'admin' &&
          role != 'superAdmin' &&
          doc.id != currentUserId) {
        batch.delete(doc.reference);
      }
    }
    await batch.commit();
  }

  void showConfirmDialog(
      BuildContext context, String title, VoidCallback onConfirm) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.warning, color: Colors.red),
            SizedBox(width: 8),
            Text(title),
          ],
        ),
        content: Text('This action cannot be undone. Continue?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context), child: Text('Cancel')),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              onConfirm();
            },
            style: TextButton.styleFrom(backgroundColor: Colors.red.shade100),
            child: Text('Reset', style: TextStyle(color: Colors.red.shade800)),
          ),
        ],
      ),
    );
  }

  Widget _summaryCard(String title, int value, Color color) {
    return Container(
      width: 160,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value.toString(),
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: _getUserRole(),
      builder: (context, roleSnapshot) {
        if (!roleSnapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final role = roleSnapshot.data;
        final canAddLecture = role == 'teacher' || role == 'hod';
        final canViewAnalytics = role == 'hod';
        final isHod = role == 'hod' || role == 'superAdmin';

        return Scaffold(
          appBar: AppBar(
            title: const Text("Admin Dashboard"),
            actions: [
              // Download button removed as per request

              /// RESET LECTURES (HOD+)
              if (isHod)
                Builder(
                  builder: (context) => IconButton(
                    icon: const Icon(Icons.cached, color: Colors.orange),
                    tooltip: 'Reset All Lectures',
                    onPressed: () => showConfirmDialog(
                      context,
                      'Reset Lectures',
                      () async {
                        await batchDeleteCollection('lectures');
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('All lectures reset!'),
                              backgroundColor: Colors.orange,
                            ),
                          );
                        }
                      },
                    ),
                  ),
                ),

              /// RESET ATTENDANCE (HOD+)
              if (isHod)
                Builder(
                  builder: (context) => IconButton(
                    icon: const Icon(Icons.event_busy, color: Colors.blue),
                    tooltip: 'Reset All Attendance',
                    onPressed: () => showConfirmDialog(
                      context,
                      'Reset Attendance',
                      () async {
                        await batchDeleteCollection('attendance');
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('All attendance reset!'),
                              backgroundColor: Colors.blue,
                            ),
                          );
                        }
                      },
                    ),
                  ),
                ),

              /// RESET STUDENTS (HOD+)
              if (isHod)
                Builder(
                  builder: (context) => IconButton(
                    icon: const Icon(Icons.group_remove, color: Colors.red),
                    tooltip: 'Reset Non-Admin Students',
                    onPressed: () => showConfirmDialog(
                      context,
                      'Reset Students',
                      deleteNonAdminUsers,
                    ),
                  ),
                ),

              if (role == 'hod' || role == 'superAdmin')
                IconButton(
                  icon: const Icon(Icons.people),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const UserManagementScreen(),
                      ),
                    );
                  },
                ),

              if (canViewAnalytics)
                IconButton(
                  icon: const Icon(Icons.analytics),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const AttendanceReportScreen(),
                      ),
                    );
                  },
                ),
              if (role == 'hod' || role == 'superAdmin')
                IconButton(
                  icon: const Icon(Icons.table_chart),
                  tooltip: 'Export College Analysis PDF',
                  onPressed: () async {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text('Generating College Analysis PDF...')),
                    );
                    await generateDepartmentReport();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('College Template PDF Exported!'),
                          backgroundColor: Colors.green,
                        ),
                      );
                    }
                  },
                ),

              if (canAddLecture)
                IconButton(
                  icon: const Icon(Icons.add),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const AddLectureScreen(),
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
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                /// Defaulter Warning
                FutureBuilder<int>(
                  future: fetchDefaulterCount(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) return const SizedBox();

                    final count = snapshot.data!;

                    if (count == 0) return const SizedBox();

                    return GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const DefaulterListScreen(),
                          ),
                        );
                      },
                      child: Container(
                        width: double.infinity,
                        margin: const EdgeInsets.all(12),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.warning, color: Colors.red),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                "$count students below 75% attendance (Tap to view)",
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.red,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),

                /// SUMMARY SECTION
                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('lectures')
                      .snapshots(),
                  builder: (context, lectureSnapshot) {
                    if (!lectureSnapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final lectureDocs = lectureSnapshot.data!.docs;
                    final totalLectures = lectureDocs.length;

                    return StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('attendance')
                          .snapshots(),
                      builder: (context, attendanceSnapshot) {
                        if (!attendanceSnapshot.hasData) {
                          return const Center(
                              child: CircularProgressIndicator());
                        }

                        final attendanceDocs = attendanceSnapshot.data!.docs;
                        final totalAttendance = attendanceDocs.length;
                        final students = attendanceDocs
                            .map((doc) {
                              final data = doc.data() as Map<String, dynamic>;
                              return data['studentId'];
                            })
                            .toSet()
                            .length;

                        return Column(
                          children: [
                            Wrap(
                              spacing: 12,
                              runSpacing: 12,
                              children: [
                                _summaryCard(
                                    "Lectures", totalLectures, Colors.blue),
                                _summaryCard(
                                    "Students", students, Colors.green),
                                _summaryCard("Attendance", totalAttendance,
                                    Colors.orange),
                              ],
                            ),
                            const SizedBox(height: 20),
                            SizedBox(
                              height: 200,
                              child: PieChart(
                                PieChartData(
                                  sections: [
                                    PieChartSectionData(
                                      value: totalAttendance.toDouble(),
                                      color: Colors.green,
                                      title: "Attendance",
                                    ),
                                    PieChartSectionData(
                                      value: totalLectures.toDouble(),
                                      color: Colors.blue,
                                      title: "Lectures",
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    );
                  },
                ),

                const SizedBox(height: 20),

                /// HOD only - Lecture List
                if (isHod)
                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('lectures')
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      final lectures = snapshot.data!.docs.map((doc) {
                        return LectureModel.fromMap(
                          doc.id,
                          doc.data() as Map<String, dynamic>,
                        );
                      }).toList();

                      return SizedBox(
                        height: 300,
                        child: ListView.builder(
                          itemCount: lectures.length,
                          itemBuilder: (context, index) {
                            final lecture = lectures[index];

                            return Card(
                              margin: const EdgeInsets.symmetric(vertical: 4),
                              child: ListTile(
                                title: Text(lecture.subject),
                                subtitle: Text(
                                    "${lecture.date} | ${lecture.startTime} - ${lecture.endTime}"),
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          AttendanceListScreen(
                                        lectureId: lecture.id,
                                      ),
                                    ),
                                  );
                                },
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.edit),
                                      onPressed: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) =>
                                                EditLectureScreen(
                                              lectureId: lecture.id,
                                              lectureData: lecture,
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.qr_code),
                                      onPressed: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) =>
                                                GenerateQRScreen(
                                              lectureId: lecture.id,
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.download),
                                      onPressed: () async {
                                        await exportAttendancePDF(lecture.id);

                                        if (context.mounted) {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            const SnackBar(
                                              content:
                                                  Text("Lecture PDF exported"),
                                            ),
                                          );
                                        }
                                      },
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete,
                                          color: Colors.red),
                                      onPressed: () async {
                                        await FirebaseFirestore.instance
                                            .collection('lectures')
                                            .doc(lecture.id)
                                            .delete();
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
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
  }
}
