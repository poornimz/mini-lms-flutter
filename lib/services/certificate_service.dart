import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:open_filex/open_filex.dart';

class CertificateService {
  static Future<void> generateAndOpen({
    required String studentName,
    required String courseTitle,
    required String instructorName,
    required String completedAtIso,
    required int certificateId,
  }) async {
    final doc = pw.Document();
    final date = DateTime.tryParse(completedAtIso) ?? DateTime.now();
    final formattedDate = '${date.day}/${date.month}/${date.year}';

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4.landscape,
        build: (pw.Context context) {
          return pw.Container(
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.blue900, width: 6),
            ),
            padding: const pw.EdgeInsets.all(24),
            child: pw.Container(
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.blue300, width: 2),
              ),
              padding: const pw.EdgeInsets.all(32),
              child: pw.Column(
                mainAxisAlignment: pw.MainAxisAlignment.center,
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  pw.Text(
                    'CERTIFICATE OF COMPLETION',
                    style: pw.TextStyle(
                      fontSize: 32,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.blue900,
                    ),
                  ),
                  pw.SizedBox(height: 24),
                  pw.Text('This is to certify that', style: const pw.TextStyle(fontSize: 18)),
                  pw.SizedBox(height: 12),
                  pw.Text(
                    studentName,
                    style: pw.TextStyle(fontSize: 30, fontWeight: pw.FontWeight.bold),
                  ),
                  pw.SizedBox(height: 12),
                  pw.Text('has successfully completed the course', style: const pw.TextStyle(fontSize: 18)),
                  pw.SizedBox(height: 12),
                  pw.Text(
                    courseTitle,
                    style: pw.TextStyle(
                      fontSize: 24,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.blue700,
                    ),
                  ),
                  pw.SizedBox(height: 32),
                  pw.Text('Instructor: $instructorName', style: const pw.TextStyle(fontSize: 14)),
                  pw.SizedBox(height: 6),
                  pw.Text('Date Issued: $formattedDate', style: const pw.TextStyle(fontSize: 14)),
                  pw.SizedBox(height: 6),
                  pw.Text('Certificate ID: LMS-$certificateId',
                      style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey)),
                ],
              ),
            ),
          );
        },
      ),
    );

    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/certificate_$certificateId.pdf');
    await file.writeAsBytes(await doc.save());
    await OpenFilex.open(file.path);
  }
}