import 'dart:io';
import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

Future<void> main() async {
  final regular = pw.Font.ttf(
    ByteData.sublistView(
      await File('assets/fonts/NotoSans-Regular.ttf').readAsBytes(),
    ),
  );
  final bold = pw.Font.ttf(
    ByteData.sublistView(
      await File('assets/fonts/NotoSans-Bold.ttf').readAsBytes(),
    ),
  );
  final document = pw.Document(
    title: 'CVHere fictional demo resume',
    author: 'CVHere',
  );

  document.addPage(
    pw.MultiPage(
      pageTheme: pw.PageTheme(
        margin: const pw.EdgeInsets.symmetric(horizontal: 46, vertical: 42),
        theme: pw.ThemeData.withFont(base: regular, bold: bold),
      ),
      footer: (context) => pw.Align(
        alignment: pw.Alignment.centerRight,
        child: pw.Text(
          'Fictional profile bundled for the CVHere guest demo',
          style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
        ),
      ),
      build: (context) => [
        pw.Text(
          'Ayesha Rahman',
          style: pw.TextStyle(
            fontSize: 27,
            fontWeight: pw.FontWeight.bold,
            color: PdfColor.fromHex('#14213D'),
          ),
        ),
        pw.SizedBox(height: 4),
        pw.Text(
          'Flutter Developer',
          style: pw.TextStyle(
            fontSize: 14,
            fontWeight: pw.FontWeight.bold,
            color: PdfColor.fromHex('#1967D2'),
          ),
        ),
        pw.SizedBox(height: 8),
        pw.Text(
          'ayesha.rahman@example.com  |  +880 1700 000000  |  Dhaka, Bangladesh',
          style: const pw.TextStyle(fontSize: 9.5),
        ),
        _section(
          'PROFILE',
          [
            pw.Text(
              'Product-minded Flutter developer focused on accessible, reliable web and mobile experiences.',
            ),
          ],
        ),
        _section(
          'EXPERIENCE',
          [
            _role(
              'Flutter Developer',
              'Example Studio',
              '2024 - Present',
              [
                'Built responsive Flutter interfaces for web and mobile.',
                'Improved release confidence with focused widget and service tests.',
              ],
            ),
            pw.SizedBox(height: 10),
            _role(
              'Software Engineering Intern',
              'Sample Labs',
              '2023 - 2024',
              [
                'Implemented REST integrations and offline-friendly workflows.',
              ],
            ),
          ],
        ),
        _section(
          'EDUCATION',
          [
            pw.Text(
              'BSc in Computer Science and Engineering - Example University',
            ),
          ],
        ),
        _section(
          'SKILLS',
          [
            pw.Text(
              'Dart, Flutter, REST APIs, Supabase, Git, accessibility, automated testing',
            ),
          ],
        ),
        _section(
          'PROJECTS',
          [
            pw.Text(
              'Local Portfolio - A privacy-conscious portfolio and document sharing application.',
            ),
          ],
        ),
      ],
    ),
  );

  final output = File('assets/demo/cvhere-demo-resume.pdf');
  await output.parent.create(recursive: true);
  await output.writeAsBytes(await document.save(), flush: true);
  stdout.writeln('${output.path} (${await output.length()} bytes)');
}

pw.Widget _section(String title, List<pw.Widget> children) => pw.Padding(
      padding: const pw.EdgeInsets.only(top: 18),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            title,
            style: pw.TextStyle(
              fontSize: 10,
              fontWeight: pw.FontWeight.bold,
              letterSpacing: 1.1,
              color: PdfColor.fromHex('#1967D2'),
            ),
          ),
          pw.SizedBox(height: 5),
          pw.Divider(height: 1, color: PdfColor.fromHex('#D6E4F7')),
          pw.SizedBox(height: 7),
          ...children,
        ],
      ),
    );

pw.Widget _role(
  String title,
  String company,
  String period,
  List<String> highlights,
) =>
    pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              '$title - $company',
              style: const pw.TextStyle(fontWeight: pw.FontWeight.bold),
            ),
            pw.Text(period, style: const pw.TextStyle(fontSize: 9)),
          ],
        ),
        pw.SizedBox(height: 4),
        ...highlights.map(
          (highlight) => pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 2),
            child: pw.Text('- $highlight'),
          ),
        ),
      ],
    );
