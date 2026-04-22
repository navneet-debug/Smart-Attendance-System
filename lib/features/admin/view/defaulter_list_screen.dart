import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class DefaulterListScreen extends StatelessWidget {
  const DefaulterListScreen({super.key});

  Future<List<Map<String, dynamic>>> fetchDefaulters() async {
    final lecturesSnapshot =
        await FirebaseFirestore.instance.collection('lectures').get();

    final attendanceSnapshot =
        await FirebaseFirestore.instance.collection('attendance').get();

    int totalLectures = lecturesSnapshot.docs.length;

    Map<String, Map<String, dynamic>> studentData = {};

    for (var doc in attendanceSnapshot.docs) {
      final data = doc.data()! as Map<String, dynamic>;
      final studentId = data['studentId'] ?? data['studentEmail'] ?? '';

      if (!studentData.containsKey(studentId)) {
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(studentId)
            .get();
        final studentName = userDoc.exists
            ? (userDoc.data()?['username'] ??
                userDoc.data()?['displayName'] ??
                userDoc.data()?['name'] ??
                userDoc.data()?['email'] ??
                studentId)
            : studentId;
        studentData[studentId] = {'name': studentName, 'present': 0};
      }

      studentData[studentId]!['present'] =
          (studentData[studentId]!['present'] as int) + 1;
    }

    List<Map<String, dynamic>> defaulters = [];

    studentData.forEach((studentId, data) {
      final present = data['present'] as int;
      final name = data['name'] as String;
      double percent = totalLectures == 0 ? 0 : (present / totalLectures) * 100;
      if (percent < 75) {
        defaulters.add({
          "student": name,
          "present": present,
          "percentage": percent,
        });
      }
    });

    return defaulters;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Defaulter Students (<75%)"),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: fetchDefaulters(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final defaulters = snapshot.data!;

          if (defaulters.isEmpty) {
            return const Center(
              child: Text("No defaulters 🎉"),
            );
          }

          return ListView.builder(
            itemCount: defaulters.length,
            itemBuilder: (context, index) {
              final student = defaulters[index];

              return Card(
                margin: const EdgeInsets.all(12),
                child: ListTile(
                  leading: const Icon(
                    Icons.warning,
                    color: Colors.red,
                  ),
                  title: Text(student["student"]),
                  subtitle: Text(
                      "Attendance: ${student["percentage"].toStringAsFixed(1)}%"),
                  trailing: Text(
                    "${student["present"]} lectures",
                    style: const TextStyle(fontWeight: FontWeight.bold),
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
