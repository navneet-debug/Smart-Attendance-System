import 'package:cloud_firestore/cloud_firestore.dart';
import 'pdf_exporter.dart';
import 'package:intl/intl.dart';
import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

Future<void> exportAllAttendance() async {
  final attendanceSnapshot =
      await FirebaseFirestore.instance.collection('attendance').get();

  List<List<String>> rows = [];

  /// Header
  rows.add(["Student ID", "Subject", "Lecture Date", "Marked Time"]);

  for (var doc in attendanceSnapshot.docs) {
    final data = doc.data();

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

    String subject = data['subject'] ?? "";

    /// Lecture Date
    String lectureDate = "";
    if (data['date'] != null) {
      lectureDate = data['date'].toString();
    }

    /// Convert Timestamp to readable time
    String markedTime = "";
    if (data['markedAt'] != null) {
      Timestamp timestamp = data['markedAt'];
      markedTime = DateFormat(
        'dd MMM yyyy, hh:mm a',
      ).format(
        timestamp.toDate(),
      );
    }

    rows.add([studentName, subject, lectureDate, markedTime]);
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
            child: pw.Text('All Attendance Report',
                style:
                    pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold)),
          ),
          pw.SizedBox(height: 20),
          pw.Table.fromTextArray(
            headers: rows[0],
            data: rows.sublist(1),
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

  await exportPdfBytes(pdfBytes, "all_attendance");
}
