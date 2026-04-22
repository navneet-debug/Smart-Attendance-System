import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:universal_html/html.dart' as html;
import 'package:path/path.dart' as p;

Future<String> exportPdfBytes(Uint8List pdfBytes, String baseName,
    {BuildContext? context}) async {
  final fileName = '$baseName.pdf';
  String? filePath;

  if (kIsWeb) {
    // Web download
    final blob = html.Blob([pdfBytes]);
    final url = html.Url.createObjectUrlFromBlob(blob);
    final anchor = html.AnchorElement(href: url)
      ..setAttribute('download', fileName)
      ..click();
    html.Url.revokeObjectUrl(url);
    if (context != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$fileName downloaded!')),
      );
    }
    return fileName;
  } else {
    // Mobile
    final directory = await getApplicationDocumentsDirectory();
    filePath = p.join(directory.path, fileName);
    final file = File(filePath);
    await file.writeAsBytes(pdfBytes);

    // Share
    await Share.shareXFiles([XFile(filePath)], text: 'Attendance PDF Report');

    if (context != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('PDF saved to ${directory.path} and shared!')),
      );
    }
    return filePath!;
  }
}
