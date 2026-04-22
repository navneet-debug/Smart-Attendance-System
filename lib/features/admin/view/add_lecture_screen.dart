import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

class AddLectureScreen extends StatefulWidget {
  const AddLectureScreen({super.key});

  @override
  State<AddLectureScreen> createState() => _AddLectureScreenState();
}

class _AddLectureScreenState extends State<AddLectureScreen> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _classroomController = TextEditingController();
  final TextEditingController _subjectController = TextEditingController();

  DateTime? selectedStartTime;
  DateTime? selectedEndTime;

  bool isLoading = false;

  /// ⏰ TIME PICKERS
  Future<void> pickStartTime() async {
    DateTime now = DateTime.now();

    final date = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: now,
      lastDate: DateTime(2100),
    );

    if (date == null) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );

    if (time == null) return;

    setState(() {
      selectedStartTime = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    });
  }

  Future<void> pickEndTime() async {
    if (selectedStartTime == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Select start time first")));
      return;
    }

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );

    if (time == null) return;

    setState(() {
      selectedEndTime = DateTime(
        selectedStartTime!.year,
        selectedStartTime!.month,
        selectedStartTime!.day,
        time.hour,
        time.minute,
      );
    });
  }

  /// 🚀 ADD LECTURE
  Future<void> addLecture() async {
    if (_titleController.text.isEmpty ||
        _classroomController.text.isEmpty ||
        _subjectController.text.isEmpty ||
        selectedStartTime == null ||
        selectedEndTime == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Fill all required fields")));
      return;
    }

    try {
      setState(() => isLoading = true);

      final user = FirebaseAuth.instance.currentUser;

      await FirebaseFirestore.instance.collection('lectures').add({
        'title': _titleController.text.trim(),
        'description': _descriptionController.text.trim(),
        'classroomName': _classroomController.text.trim(),
        'subject': _subjectController.text.trim(),

        'date': DateFormat('MMMM dd, yyyy').format(selectedStartTime!),
        'startTime': DateFormat('HH:mm').format(selectedStartTime!),
        'endTime': DateFormat('HH:mm').format(selectedEndTime!),

        'expiryTime': Timestamp.fromDate(selectedEndTime!),

        'createdAt': Timestamp.now(),
        'createdBy': user?.uid,
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Lecture Added Successfully")),
      );

      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Add Lecture")),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),

        child: Column(
          children: [
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(labelText: "Lecture Title"),
            ),

            const SizedBox(height: 10),

            TextField(
              controller: _descriptionController,
              decoration: const InputDecoration(labelText: "Description"),
            ),

            const SizedBox(height: 10),

            TextField(
              controller: _classroomController,
              decoration: const InputDecoration(labelText: "Classroom Name"),
            ),

            const SizedBox(height: 10),

            TextField(
              controller: _subjectController,
              decoration: const InputDecoration(labelText: "Subject"),
            ),

            const SizedBox(height: 20),

            Row(
              children: [
                Expanded(
                  child: Text(
                    selectedStartTime == null
                        ? "No start time"
                        : DateFormat(
                            'MMMM dd, yyyy HH:mm',
                          ).format(selectedStartTime!),
                  ),
                ),
                ElevatedButton(
                  onPressed: pickStartTime,
                  child: const Text("Start Time"),
                ),
              ],
            ),

            const SizedBox(height: 10),

            Row(
              children: [
                Expanded(
                  child: Text(
                    selectedEndTime == null
                        ? "No end time"
                        : DateFormat('HH:mm').format(selectedEndTime!),
                  ),
                ),
                ElevatedButton(
                  onPressed: pickEndTime,
                  child: const Text("End Time"),
                ),
              ],
            ),

            const SizedBox(height: 20),

            isLoading
                ? const CircularProgressIndicator()
                : ElevatedButton(
                    onPressed: addLecture,
                    child: const Text("Add Lecture"),
                  ),
          ],
        ),
      ),
    );
  }
}
