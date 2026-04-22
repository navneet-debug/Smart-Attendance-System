import 'dart:convert';
import 'dart:html' as html;
import 'package:csv/csv.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

Future<void> exportAttendanceCSV(String lectureId) async {

  final snapshot = await FirebaseFirestore.instance
      .collection('attendance')
      .where('lectureId', isEqualTo: lectureId)
      .get();

  List<List<dynamic>> rows = [];

  rows.add(["Student ID", "Lecture ID"]);

  for (var doc in snapshot.docs) {
    final data = doc.data();

    rows.add([
      data['studentId'],
      data['lectureId']
    ]);
  }

  String csv = const ListToCsvConverter().convert(rows);

  final bytes = utf8.encode(csv);

  final blob = html.Blob([bytes]);

  final url = html.Url.createObjectUrlFromBlob(blob);

  html.AnchorElement(href: url)
    ..setAttribute("download", "attendance_$lectureId.csv")
    ..click();

  html.Url.revokeObjectUrl(url);
}