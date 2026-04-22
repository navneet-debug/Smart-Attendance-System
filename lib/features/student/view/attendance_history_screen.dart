import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AttendanceHistoryScreen extends StatelessWidget {
  const AttendanceHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {

    final studentId = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      appBar: AppBar(
        title: const Text("My Attendance"),
      ),

      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('lectures')
            .snapshots(),
        builder: (context, lectureSnapshot) {

          if (!lectureSnapshot.hasData) {
            return const Center(
                child: CircularProgressIndicator());
          }

          final lectures = lectureSnapshot.data!.docs;

          return FutureBuilder<QuerySnapshot>(
            future: FirebaseFirestore.instance
                .collection('attendance')
                .where('studentId', isEqualTo: studentId)
                .get(),
            builder: (context, attendanceSnapshot) {

              if (!attendanceSnapshot.hasData) {
                return const Center(
                    child: CircularProgressIndicator());
              }

              final attendanceDocs =
                  attendanceSnapshot.data!.docs;

              final attendedLectureIds = attendanceDocs
                  .map((doc) =>
              (doc.data() as Map<String, dynamic>)['lectureId'])
                  .toSet();

              int attendedCount = attendedLectureIds.length;
              int totalLectures = lectures.length;

              double percentage = totalLectures == 0
                  ? 0
                  : (attendedCount / totalLectures) * 100;

              return Column(
                children: [

                  /// Attendance Summary
                  Card(
                    margin: const EdgeInsets.all(12),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [

                          Text(
                              "Total Lectures: $totalLectures"),

                          Text(
                              "Attended: $attendedCount"),

                          const SizedBox(height: 8),

                          Text(
                            "Attendance: ${percentage.toStringAsFixed(1)}%",
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: percentage >= 75
                                  ? Colors.green
                                  : Colors.red,
                            ),
                          ),

                        ],
                      ),
                    ),
                  ),

                  const Divider(),

                  /// Lecture Attendance List
                  Expanded(
                    child: ListView.builder(
                      itemCount: lectures.length,
                      itemBuilder: (context, index) {

                        final lecture = lectures[index];
                        final data =
                        lecture.data() as Map<String, dynamic>;

                        final lectureId = lecture.id;

                        final isPresent =
                        attendedLectureIds.contains(lectureId);

                        return ListTile(
                          title: Text(data['subject'] ?? ""),
                          subtitle: Text(
                              "${data['date']} | ${data['startTime']}"),

                          trailing: Icon(
                            isPresent
                                ? Icons.check_circle
                                : Icons.cancel,
                            color: isPresent
                                ? Colors.green
                                : Colors.red,
                          ),
                        );
                      },
                    ),
                  ),

                ],
              );
            },
          );
        },
      ),
    );
  }
}