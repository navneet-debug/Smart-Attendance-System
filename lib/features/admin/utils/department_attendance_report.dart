import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'pdf_exporter.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

Future<void> generateDepartmentReport() async {
  // Fetch real data from Firestore
  final lecturesSnapshot =
      await FirebaseFirestore.instance.collection('lectures').get();
  final attendanceSnapshot =
      await FirebaseFirestore.instance.collection('attendance').get();

  // Group lectures by subject
  Map<String, int> subjectLectures = {};
  for (var doc in lecturesSnapshot.docs) {
    final data = doc.data();
    final subject = data['subject'] ?? 'Unknown';
    subjectLectures[subject] = (subjectLectures[subject] ?? 0) + 1;
  }

  List<String> subjects = subjectLectures.keys.toList();
  if (subjects.isEmpty) subjects = ['No Lectures'];

// Get unique students with ID->name map
  Map<String, String> studentNames = {};
  final usersSnapshot =
      await FirebaseFirestore.instance.collection('users').get();
  for (var userDoc in usersSnapshot.docs) {
    final userData = userDoc.data();
    final uid = userDoc.id;
    final name = userData['username'] ??
        userData['displayName'] ??
        userData['name'] ??
        userData['email'] ??
        uid;
    studentNames[uid] = name;
  }

  // Get unique student IDs from attendance
  Set<String> studentIds = {};
  for (var doc in attendanceSnapshot.docs) {
    final data = doc.data();
    final studentId = data['studentId'] ?? data['studentEmail'] ?? 'Unknown';
    studentIds.add(studentId);
  }
  final studentIdList = studentIds.toList()..sort();

  // Build rows
  List<List<dynamic>> rows = [];
  rows.add([
    'Sr.',
    'Student',
    ...subjects,
    'Total Lectures',
    'Present',
    'Absent',
    'Grand %',
    'Remark'
  ]);

  List<double> allPercents = [];

  for (int i = 0; i < studentIdList.length; i++) {
    final studentId = studentIdList[i];
    final studentName = studentNames[studentId] ?? studentId;
    List<dynamic> row = [i + 1, studentName];
    int totalPresent = 0;
    int totalLecturesCount = 0;

    for (String subject in subjects) {
      final subjectAttendance = attendanceSnapshot.docs.where((doc) {
        final data = doc.data();
        final attStudentId = data['studentId'] ?? data['studentEmail'] ?? '';
        return attStudentId == studentId && data['subject'] == subject;
      }).length;
      row.add('$subjectAttendance/${subjectLectures[subject]}');
      totalPresent += subjectAttendance;
      totalLecturesCount += subjectLectures[subject] ?? 0;
    }

    int absent = totalLecturesCount - totalPresent;
    double percent;
    if (totalLecturesCount > 0) {
      percent = totalPresent / totalLecturesCount * 100;
    } else {
      percent = 0;
    }
    allPercents.add(percent);

    String remark = percent >= 85
        ? 'Excellent'
        : percent >= 75
            ? 'Good'
            : percent >= 65
                ? 'Average'
                : 'Defaulter';

    row.add(totalLecturesCount);
    row.add(totalPresent);
    row.add(absent);
    row.add('${percent.toStringAsFixed(1)}%');
    row.add(remark);

    rows.add(row);
  }

  // Summary stats
  double avg = allPercents.isNotEmpty
      ? allPercents.reduce((a, b) => a + b) / allPercents.length
      : 0;
  double high = 0;
  double low = 100;
  if (allPercents.isNotEmpty) {
    high = allPercents.reduce((a, b) => a > b ? a : b);
    low = allPercents.reduce((a, b) => a < b ? a : b);
  }

  final pdf = pw.Document();

  pdf.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4.landscape,
      margin: pw.EdgeInsets.all(40),
      header: (context) => pw.Container(
        padding: pw.EdgeInsets.only(bottom: 10),
        decoration: pw.BoxDecoration(
          border: pw.Border(
              bottom: pw.BorderSide(width: 2, color: PdfColors.blue800)),
        ),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text('Vimeet',
                    style: pw.TextStyle(
                        fontSize: 18, fontWeight: pw.FontWeight.bold)),
                pw.Text('Computer Engineering Department (C-Scheme)',
                    style: pw.TextStyle(fontSize: 14)),
                pw.Text('TE Attendance Report (College Template)',
                    style: pw.TextStyle(fontSize: 14)),
              ],
            ),
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text('Period: Semester 2025-26',
                    style: pw.TextStyle(fontSize: 12)),
                pw.Text('Batch: TE-A', style: pw.TextStyle(fontSize: 12)),
              ],
            ),
          ],
        ),
      ),
      build: (context) => [
        pw.SizedBox(height: 20),
        pw.Table(
          border: pw.TableBorder.all(color: PdfColors.grey300),
          defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
          children: [
            // Header
            pw.TableRow(
              decoration: pw.BoxDecoration(color: PdfColors.blue800),
              children: rows[0].asMap().entries.map((entry) {
                return pw.Container(
                  padding: pw.EdgeInsets.all(8),
                  child: pw.Text(
                    entry.value.toString(),
                    style: pw.TextStyle(
                      color: PdfColors.white,
                      fontWeight: pw.FontWeight.bold,
                      fontSize: 10,
                    ),
                  ),
                );
              }).toList(),
            ),
            // Data rows with conditional coloring
            ...rows.sublist(1).map((row) {
              final rowData = row as List<dynamic>;
              final percentStr = rowData[rowData.length - 2]
                  .toString()
                  .replaceAll('%', '')
                  .trim();
              final percent = double.tryParse(percentStr) ?? 0.0;
              final isDefaulter = percent < 75;
              return pw.TableRow(
                decoration: isDefaulter
                    ? pw.BoxDecoration(color: PdfColors.red100)
                    : pw.BoxDecoration(color: PdfColors.white),
                children: rowData
                    .asMap()
                    .entries
                    .map((cellEntry) => pw.Container(
                          padding: pw.EdgeInsets.all(6),
                          child: pw.Text(
                            cellEntry.value.toString(),
                            style: pw.TextStyle(
                              color: isDefaulter
                                  ? PdfColors.red800
                                  : PdfColors.black,
                              fontSize: 8,
                              fontWeight: isDefaulter
                                  ? pw.FontWeight.bold
                                  : pw.FontWeight.normal,
                            ),
                          ),
                        ))
                    .toList(),
              );
            }).toList(),
          ],
        ),
        pw.Spacer(),
        pw.Divider(),
        pw.Padding(
          padding: pw.EdgeInsets.all(20),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceEvenly,
            children: [
              pw.Column(children: [
                pw.Text('Class Advisor'),
                pw.Container(
                  height: 40,
                  decoration: pw.BoxDecoration(
                    border: pw.Border(bottom: pw.BorderSide()),
                  ),
                ),
              ]),
              pw.Column(children: [
                pw.Text('HOD'),
                pw.Container(
                  height: 40,
                  decoration: pw.BoxDecoration(
                    border: pw.Border(bottom: pw.BorderSide()),
                  ),
                ),
              ]),
              pw.Text(
                  'Generated: ${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now())}',
                  style: pw.TextStyle(fontSize: 10)),
            ],
          ),
        ),
      ],
      footer: (context) => pw.Container(
        padding: pw.EdgeInsets.all(10),
        decoration: pw.BoxDecoration(
          border: pw.Border(top: pw.BorderSide(color: PdfColors.grey300)),
        ),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
                'Summary: Avg: ${avg.toStringAsFixed(1)}% | Highest: ${high.toStringAsFixed(1)}% | Lowest: ${low.toStringAsFixed(1)}%',
                style: pw.TextStyle(fontSize: 10)),
            pw.Text('Page ${context.pageNumber} of ${context.pagesCount}',
                style: pw.TextStyle(fontSize: 10)),
          ],
        ),
      ),
    ),
  );

  final bytes = await pdf.save();
  final Uint8List pdfBytes = Uint8List.fromList(bytes);

  await exportPdfBytes(pdfBytes, 'CSE_TE-A_Attendance_Report');
}
