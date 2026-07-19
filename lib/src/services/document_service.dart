import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:file_saver/file_saver.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/resume_draft.dart';
import '../models/resume_template.dart';
import 'template_catalog.dart';

enum CvImportKind { document, latex }

class SelectedCvFile {
  const SelectedCvFile({required this.name, required this.kind});

  final String name;
  final CvImportKind kind;
}

class DocumentService {
  DocumentService._();

  static Future<SelectedCvFile?> pickCvFile(CvImportKind kind) async {
    final List<String> extensions = kind == CvImportKind.latex
        ? <String>['tex', 'zip']
        : <String>['pdf', 'doc', 'docx', 'png', 'jpg', 'jpeg'];
    final FilePickerResult? result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: extensions,
      allowMultiple: false,
      withData: false,
    );
    if (result == null || result.files.isEmpty) {
      return null;
    }
    return SelectedCvFile(name: result.files.single.name, kind: kind);
  }

  static Future<Uint8List> buildResume(
    ResumeDraft draft, {
    PdfPageFormat pageFormat = PdfPageFormat.a4,
  }) async {
    final ResumeTemplate template = TemplateCatalog.resolve(draft.templateId);
    final _PdfTemplateStyle style = _PdfTemplateStyle.fromTemplate(template);
    final pw.Document document = pw.Document(
      title: '${draft.fullName.trim().isEmpty ? 'CVHere' : draft.fullName} CV',
      author: draft.fullName.trim(),
    );

    document.addPage(
      pw.MultiPage(
        pageFormat: pageFormat,
        margin: style.margin,
        build: (pw.Context context) => <pw.Widget>[
          ..._header(draft, style),
          for (final ResumeSection section in template.sectionOrder)
            ..._section(section, draft, style),
        ],
      ),
    );

    return document.save();
  }

  static Future<void> downloadResume(ResumeDraft draft) async {
    final Uint8List bytes = await buildResume(draft);
    await FileSaver.instance.saveAs(
      name: '${_safeName(draft.fullName)}-cv',
      bytes: bytes,
      fileExtension: 'pdf',
      mimeType: MimeType.pdf,
    );
  }

  static Future<void> printResume(ResumeDraft draft) async {
    await Printing.layoutPdf(
      name: '${_safeName(draft.fullName)}-resume.pdf',
      onLayout: (PdfPageFormat format) =>
          buildResume(draft, pageFormat: format),
    );
  }

  static Future<void> shareResume(ResumeDraft draft) async {
    await Printing.sharePdf(
      bytes: await buildResume(draft),
      filename: '${_safeName(draft.fullName)}-cv.pdf',
    );
  }

  static List<pw.Widget> _header(ResumeDraft draft, _PdfTemplateStyle style) {
    final List<String> contactDetails = <String>[
      draft.email,
      draft.phone,
      draft.location,
    ].where((String value) => value.trim().isNotEmpty).toList();
    final List<pw.Widget> children = <pw.Widget>[];

    if (draft.fullName.trim().isNotEmpty) {
      children.add(
        pw.Text(
          draft.fullName.trim(),
          style: pw.TextStyle(
            color: style.ink,
            fontSize: style.nameSize,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
      );
    }
    if (draft.role.trim().isNotEmpty) {
      children.add(pw.SizedBox(height: style.roleSpacing));
      children.add(
        pw.Text(
          draft.role.trim(),
          style: pw.TextStyle(
            color: style.accent,
            fontSize: style.roleSize,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
      );
    }
    if (contactDetails.isNotEmpty) {
      children.add(pw.SizedBox(height: 7));
      children.add(
        pw.Text(
          contactDetails.join('  |  '),
          style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
        ),
      );
    }
    if (children.isNotEmpty) {
      children.add(pw.SizedBox(height: style.headerSpacing));
      children.add(pw.Container(height: style.ruleHeight, color: style.accent));
      children.add(pw.SizedBox(height: style.sectionSpacing));
    }
    return children;
  }

  static List<pw.Widget> _section(
    ResumeSection section,
    ResumeDraft draft,
    _PdfTemplateStyle style,
  ) {
    switch (section) {
      case ResumeSection.summary:
        if (draft.summary.trim().isEmpty) return const <pw.Widget>[];
        return <pw.Widget>[
          _sectionHeading('PROFILE', style),
          pw.SizedBox(height: 6),
          pw.Text(
            draft.summary.trim(),
            style: const pw.TextStyle(fontSize: 10.5, lineSpacing: 3),
          ),
          pw.SizedBox(height: style.sectionSpacing),
        ];
      case ResumeSection.experience:
        final List<ResumeExperience> experiences = draft.experiences
            .where((ResumeExperience item) => !item.isEmpty)
            .toList();
        if (experiences.isEmpty) return const <pw.Widget>[];
        return <pw.Widget>[
          _sectionHeading('EXPERIENCE & PROJECTS', style),
          pw.SizedBox(height: 7),
          for (final ResumeExperience experience in experiences) ...<pw.Widget>[
            _experience(experience, style),
            pw.SizedBox(height: 10),
          ],
          pw.SizedBox(height: style.sectionSpacing - 10),
        ];
      case ResumeSection.education:
        final List<ResumeEducation> education = draft.education
            .where((ResumeEducation item) => !item.isEmpty)
            .toList();
        if (education.isEmpty) return const <pw.Widget>[];
        return <pw.Widget>[
          _sectionHeading('EDUCATION', style),
          pw.SizedBox(height: 7),
          for (final ResumeEducation item in education) ...<pw.Widget>[
            if (item.credential.trim().isNotEmpty)
              pw.Text(
                item.credential.trim(),
                style: const pw.TextStyle(
                  fontSize: 10.5,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            if (item.institution.trim().isNotEmpty ||
                item.date.trim().isNotEmpty)
              pw.Text(
                <String>[item.institution, item.date]
                    .where((String value) => value.trim().isNotEmpty)
                    .join(' - '),
                style: const pw.TextStyle(
                  fontSize: 9.5,
                  color: PdfColors.grey700,
                ),
              ),
            pw.SizedBox(height: 10),
          ],
          pw.SizedBox(height: style.sectionSpacing - 10),
        ];
      case ResumeSection.skills:
        final List<String> skills = draft.skills
            .where((String item) => item.trim().isNotEmpty)
            .toList();
        if (skills.isEmpty) return const <pw.Widget>[];
        return <pw.Widget>[
          _sectionHeading('SKILLS', style),
          pw.SizedBox(height: 7),
          pw.Text(skills.join('  |  '),
              style: const pw.TextStyle(fontSize: 9.5)),
        ];
    }
  }

  static pw.Widget _sectionHeading(String label, _PdfTemplateStyle style) {
    return pw.Text(
      label,
      style: pw.TextStyle(
        color: style.ink,
        fontSize: style.sectionTitleSize,
        letterSpacing: style.sectionLetterSpacing,
        fontWeight: pw.FontWeight.bold,
      ),
    );
  }

  static pw.Widget _experience(
    ResumeExperience experience,
    _PdfTemplateStyle style,
  ) {
    final List<String> datesAndLocation = <String>[
      experience.dateRange,
      experience.location,
    ].where((String value) => value.trim().isNotEmpty).toList();
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: <pw.Widget>[
        if (experience.role.trim().isNotEmpty || datesAndLocation.isNotEmpty)
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: <pw.Widget>[
              if (experience.role.trim().isNotEmpty)
                pw.Expanded(
                  child: pw.Text(
                    experience.role.trim(),
                    style: const pw.TextStyle(
                      fontSize: 10.5,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                )
              else
                pw.Spacer(),
              if (datesAndLocation.isNotEmpty)
                pw.Text(
                  datesAndLocation.join(' | '),
                  style: const pw.TextStyle(
                    fontSize: 9,
                    color: PdfColors.grey700,
                  ),
                ),
            ],
          ),
        if (experience.organization.trim().isNotEmpty)
          pw.Text(
            experience.organization.trim(),
            style: pw.TextStyle(fontSize: 9.5, color: style.accent),
          ),
        if (experience.highlights.isNotEmpty) pw.SizedBox(height: 4),
        for (final String bullet in experience.highlights
            .where((String item) => item.trim().isNotEmpty))
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 2),
            child: pw.Text(
              '-  ${bullet.trim()}',
              style: const pw.TextStyle(fontSize: 9.5),
            ),
          ),
      ],
    );
  }

  static String _safeName(String value) {
    final String normalized =
        value.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-');
    return normalized.isEmpty ? 'resume' : normalized;
  }
}

class _PdfTemplateStyle {
  const _PdfTemplateStyle({
    required this.accent,
    required this.ink,
    required this.margin,
    required this.nameSize,
    required this.roleSize,
    required this.roleSpacing,
    required this.headerSpacing,
    required this.ruleHeight,
    required this.sectionSpacing,
    required this.sectionTitleSize,
    required this.sectionLetterSpacing,
  });

  factory _PdfTemplateStyle.fromTemplate(ResumeTemplate template) {
    final PdfColor accent = PdfColor.fromHex(template.accentHex);
    switch (template.headerStyle) {
      case ResumeHeaderStyle.editorial:
        return _PdfTemplateStyle(
          accent: accent,
          ink: PdfColor.fromHex('#101B2D'),
          margin: const pw.EdgeInsets.all(38),
          nameSize: 28,
          roleSize: 14,
          roleSpacing: 4,
          headerSpacing: 10,
          ruleHeight: 1.5,
          sectionSpacing: 14,
          sectionTitleSize: 10,
          sectionLetterSpacing: 0.8,
        );
      case ResumeHeaderStyle.essential:
        return _PdfTemplateStyle(
          accent: accent,
          ink: PdfColor.fromHex('#101B2D'),
          margin: const pw.EdgeInsets.symmetric(horizontal: 34, vertical: 32),
          nameSize: 24,
          roleSize: 11.5,
          roleSpacing: 3,
          headerSpacing: 8,
          ruleHeight: 0.8,
          sectionSpacing: 12,
          sectionTitleSize: 9.5,
          sectionLetterSpacing: 0.45,
        );
      case ResumeHeaderStyle.graduate:
        return _PdfTemplateStyle(
          accent: accent,
          ink: PdfColor.fromHex('#101B2D'),
          margin: const pw.EdgeInsets.all(36),
          nameSize: 26,
          roleSize: 13,
          roleSpacing: 5,
          headerSpacing: 11,
          ruleHeight: 2.2,
          sectionSpacing: 15,
          sectionTitleSize: 10.5,
          sectionLetterSpacing: 0.7,
        );
    }
  }

  final PdfColor accent;
  final PdfColor ink;
  final pw.EdgeInsets margin;
  final double nameSize;
  final double roleSize;
  final double roleSpacing;
  final double headerSpacing;
  final double ruleHeight;
  final double sectionSpacing;
  final double sectionTitleSize;
  final double sectionLetterSpacing;
}
