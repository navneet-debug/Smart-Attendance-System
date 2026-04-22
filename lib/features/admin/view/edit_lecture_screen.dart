import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../lecture/model/lecture_model.dart';

class EditLectureScreen extends StatefulWidget {
  final String lectureId;
  final LectureModel lectureData;

  const EditLectureScreen({
    super.key,
    required this.lectureId,
    required this.lectureData,
  });

  @override
  State<EditLectureScreen> createState() => _EditLectureScreenState();
}

class _EditLectureScreenState extends State<EditLectureScreen> {

  late TextEditingController subjectController;
  late TextEditingController classroomController;
  late TextEditingController dateController;
  late TextEditingController startController;
  late TextEditingController endController;

  @override
  void initState() {
    super.initState();

    subjectController =
        TextEditingController(text: widget.lectureData.subject);

    classroomController =
        TextEditingController(text: widget.lectureData.classroomName);

    dateController =
        TextEditingController(text: widget.lectureData.date);

    startController =
        TextEditingController(text: widget.lectureData.startTime);

    endController =
        TextEditingController(text: widget.lectureData.endTime);
  }

  Future<void> updateLecture() async {

    await FirebaseFirestore.instance
        .collection('lectures')
        .doc(widget.lectureId)
        .update({

      "subject": subjectController.text.trim(),
      "classroomName": classroomController.text.trim(),
      "date": dateController.text.trim(),
      "startTime": startController.text.trim(),
      "endTime": endController.text.trim(),

    });

    if (!mounted) return;

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      appBar: AppBar(
        title: const Text("Edit Lecture"),
      ),

      body: Padding(
        padding: const EdgeInsets.all(20),

        child: Column(
          children: [

            TextField(
              controller: subjectController,
              decoration: const InputDecoration(
                labelText: "Subject",
              ),
            ),

            TextField(
              controller: classroomController,
              decoration: const InputDecoration(
                labelText: "Classroom",
              ),
            ),

            TextField(
              controller: dateController,
              decoration: const InputDecoration(
                labelText: "Date",
              ),
            ),

            TextField(
              controller: startController,
              decoration: const InputDecoration(
                labelText: "Start Time",
              ),
            ),

            TextField(
              controller: endController,
              decoration: const InputDecoration(
                labelText: "End Time",
              ),
            ),

            const SizedBox(height: 20),

            ElevatedButton(
              onPressed: updateLecture,
              child: const Text("Update Lecture"),
            )

          ],
        ),
      ),
    );
  }
}