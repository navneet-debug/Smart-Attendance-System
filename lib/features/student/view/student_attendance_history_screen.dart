import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

class StudentAttendanceHistoryScreen extends StatelessWidget {
  const StudentAttendanceHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {

    final studentId = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      appBar: AppBar(
        title: const Text("My Attendance History"),
      ),

      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('attendance')
            .where('studentId', isEqualTo: studentId)
            .orderBy('markedAt', descending: true)
            .snapshots(),

        builder: (context, snapshot) {

          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Text("No attendance recorded yet"),
            );
          }

          final docs = snapshot.data!.docs;

          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (context, index) {

              final data =
              docs[index].data() as Map<String, dynamic>;

              final subject = data['subject'] ?? "Unknown";

              final lectureDate = data['date'] ?? "";

              String markedTime = "";

              if (data['markedAt'] != null) {

                final timestamp =
                data['markedAt'] as Timestamp;

                markedTime = DateFormat(
                    'dd MMM yyyy, hh:mm a')
                    .format(timestamp.toDate());
              }

              return Card(
                margin: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 8),

                child: ListTile(

                  leading: const Icon(
                    Icons.check_circle,
                    color: Colors.green,
                  ),

                  title: Text(subject),

                  subtitle: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [

                      Text("Lecture Date: $lectureDate"),

                      Text("Marked: $markedTime"),

                    ],
                  ),

                ),
              );
            },
          );
        },
      ),
    );
  }
}