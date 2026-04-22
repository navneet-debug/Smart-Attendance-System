import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'pdf_exporter.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

Future<void> exportAttendancePDF(String lectureId) async {
  final snapshot = await FirebaseFirestore.instance
      .collection('attendance')
      .where('lectureId', isEqualTo: lectureId)
      .get();

  List<List<dynamic>> rows = [];

  rows.add(["Student ID", "Lecture ID", "Subject", "Date", "Marked At"]);

  for (var doc in snapshot.docs) {
    final data = doc.data();

    String subject = data['subject'] ?? '';
    String date = data['date'] ?? '';
    String markedAt = '';
    if (data['markedAt'] != null) {
      final timestamp = data['markedAt'] as Timestamp;
      markedAt = DateFormat('dd MMM yyyy, hh:mm a').format(timestamp.toDate());
    }

    final studentId = data['studentId'] ?? '';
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

    rows.add([
      studentName,
      data['lectureId'],
      subject,
      date,
      markedAt,
    ]);
  }

  // Generate PDF
  final pdf = pw.Document();

  pdf.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4.landscape,
      margin: pw.EdgeInsets.all(30),
      build: (pw.Context context) {
        return [
          pw.Header(
              level: 0,
              child: pw.Text('Attendance Report - Lecture $lectureId',
                  style: pw.TextStyle(
                      fontSize: 24, fontWeight: pw.FontWeight.bold))),
          pw.SizedBox(height: 20),
          pw.Table.fromTextArray(
            headers: [
              'Student ID',
              'Lecture ID',
              'Subject',
              'Date',
              'Marked At'
            ],
            data: rows,
            headerStyle:
                pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12),
            headerDecoration: pw.BoxDecoration(color: PdfColors.blue100),
            cellHeight: 30,
            cellStyle: pw.TextStyle(fontSize: 10),
          ),
          pw.SizedBox(height: 20),
          pw.Container(
            alignment: pw.Alignment.centerRight,
            child: pw.Text('Total Records: ${rows.length - 1}',
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
          ),
          pw.SizedBox(height: 10),
          pw.Text('Generated: ${DateTime.now().toString().substring(0, 19)}',
              style: pw.TextStyle(fontSize: 10, color: PdfColors.grey800)),
        ];
      },
    ),
  );

  final bytes = await pdf.save();
  final Uint8List pdfBytes = Uint8List.fromList(bytes);

  await exportPdfBytes(pdfBytes, "attendance_$lectureId");
}
