import 'dart:io';
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:path_provider/path_provider.dart';
import 'package:open_filex/open_filex.dart';

import '../utils/member_display.dart';
import '../widgets/ebla_logo.dart';

class ProjectPdfExporter {
  static Future<void> sharePdf({
    required Map<String, dynamic> project,
    List<Map<String, dynamic>> members = const [],
    Map<String, dynamic>? supervisor,
  }) async {
    final doc = await _buildDocument(project, members, supervisor);
    final title = (project['title'] ?? 'project').toString().replaceAll(RegExp(r'[^\w\s-]'), '');
    await Printing.sharePdf(bytes: await doc.save(), filename: '$title.pdf');
  }

  static Future<String?> savePdf({
    required Map<String, dynamic> project,
    List<Map<String, dynamic>> members = const [],
    Map<String, dynamic>? supervisor,
  }) async {
    final doc = await _buildDocument(project, members, supervisor);
    final bytes = await doc.save();
    final title = (project['title'] ?? 'project').toString().replaceAll(RegExp(r'[^\w\s-]'), '');
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/$title.pdf');
    await file.writeAsBytes(bytes);
    return file.path;
  }

  static Future<void> saveAndOpen({
    required Map<String, dynamic> project,
    List<Map<String, dynamic>> members = const [],
    Map<String, dynamic>? supervisor,
  }) async {
    final path = await savePdf(project: project, members: members, supervisor: supervisor);
    if (path != null) await OpenFilex.open(path);
  }

  static Future<pw.Document> _buildDocument(
    Map<String, dynamic> project,
    List<Map<String, dynamic>> members,
    Map<String, dynamic>? supervisor,
  ) async {
    final font = await PdfGoogleFonts.amiriRegular();
    final fontBold = await PdfGoogleFonts.amiriBold();
    final logoBytes = (await rootBundle.load(EblaLogo.assetPath)).buffer.asUint8List();
    final logoImage = pw.MemoryImage(logoBytes);

    pw.Widget h(String t) => pw.Padding(
          padding: const pw.EdgeInsets.only(top: 10, bottom: 4),
          child: pw.Text(t, style: pw.TextStyle(font: fontBold, fontSize: 14)),
        );

    pw.Widget p(String t) => pw.Text(t, style: pw.TextStyle(font: font, fontSize: 12), textDirection: pw.TextDirection.rtl);

    final techs = (project['technologies'] as List?)?.join(', ') ?? '—';
    final status = _statusAr('${project['status']}');
    final enrolled = project['enrolledCount'] ?? 0;
    final max = project['maxStudents'] ?? 0;

    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        textDirection: pw.TextDirection.rtl,
        build: (ctx) => [
          pw.Center(
            child: pw.Image(logoImage, width: 72, height: 72, fit: pw.BoxFit.contain),
          ),
          pw.SizedBox(height: 8),
          pw.Center(
            child: pw.Text(
              'جامعة إيبلا الخاصة',
              style: pw.TextStyle(font: fontBold, fontSize: 16),
              textDirection: pw.TextDirection.rtl,
            ),
          ),
          pw.SizedBox(height: 6),
          pw.Center(child: p('مشروع التخرج')),
          pw.Divider(),
          h('العنوان'),
          p('${project['title'] ?? ''}'),
          h('الوصف'),
          p('${project['description'] ?? ''}'),
          h('التقنيات'),
          p(techs),
          h('الحالة'),
          p('$status — $enrolled/$max طلاب'),
          if (members.isNotEmpty) ...[
            h('أعضاء الفريق'),
            ...members.map((m) => p('• ${MemberDisplay.name(m)}${MemberDisplay.subtitle(m).isNotEmpty ? ' — ${MemberDisplay.subtitle(m)}' : ''}')),
          ],
          if (supervisor != null) ...[
            h('المشرف'),
            p('${supervisor['name'] ?? ''} — ${supervisor['email'] ?? ''}'),
          ],
          pw.Spacer(),
          pw.Divider(),
          pw.Text(
            'تم التصدير من تطبيق مشاريع إيبلا',
            style: pw.TextStyle(font: font, fontSize: 10, color: PdfColors.grey700),
            textDirection: pw.TextDirection.rtl,
          ),
        ],
      ),
    );
    return doc;
  }

  static String _statusAr(String s) => switch (s) {
        'recruiting' => 'تجنيد الفريق',
        'pending_supervisor' => 'بانتظار المشرف',
        'approved' => 'موافق عليه',
        'rejected' => 'مرفوض',
        _ => s,
      };
}
