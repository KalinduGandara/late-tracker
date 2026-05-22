import 'dart:io';

import 'package:csv/csv.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../../data/models/app_settings.dart';
import '../../data/models/monthly_summary.dart';
import '../utils/date_helpers.dart';
import '../utils/time_utils.dart';

/// Builds and shares monthly reports as CSV or PDF files.
class ExportService {
  ExportService._();

  static final ExportService instance = ExportService._();

  /// Writes a CSV report for [summary] to a temp file and opens the share
  /// sheet. Returns the generated file.
  Future<File> exportMonthlyCsv(
    MonthlySummary summary,
    AppSettings settings,
  ) async {
    final use24 = settings.use24HourFormat;
    final rows = <List<dynamic>>[
      ['Date', 'Weekday', 'Arrival', 'Shift start', 'Late', 'Note'],
      for (final e in summary.entries)
        [
          DateFormat('yyyy-MM-dd').format(e.date),
          DateHelpers.weekdayShort(e.date),
          TimeUtils.formatTime(e.arrivalTime, use24Hour: use24),
          TimeUtils.formatMinutesAsTime(e.shiftStartMinutes, use24Hour: use24),
          TimeUtils.formatDuration(e.lateMinutes),
          e.note ?? '',
        ],
      [],
      ['Total late', TimeUtils.formatDuration(summary.totalLateMinutes)],
      ['Late days', summary.lateDays],
      ['Recorded days', summary.recordedDays],
    ];

    final csv = const ListToCsvConverter().convert(rows);
    final file = await _writeFile(
      'late_tracker_${DateHelpers.dayKey(summary.month).substring(0, 7)}.csv',
      csv,
    );
    await _share(file, 'Late Tracker — ${DateHelpers.monthLabel(summary.month)}');
    return file;
  }

  /// Builds a styled PDF report for [summary] and opens the share sheet.
  Future<File> exportMonthlyPdf(
    MonthlySummary summary,
    AppSettings settings,
  ) async {
    final use24 = settings.use24HourFormat;
    final doc = pw.Document();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) => [
          pw.Header(
            level: 0,
            child: pw.Text(
              'Late Tracker Report',
              style: pw.TextStyle(
                fontSize: 24,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ),
          pw.Text(
            DateHelpers.monthLabel(summary.month),
            style: const pw.TextStyle(fontSize: 14, color: PdfColors.grey700),
          ),
          pw.SizedBox(height: 16),
          _pdfSummaryBox(summary),
          pw.SizedBox(height: 20),
          pw.TableHelper.fromTextArray(
            headerDecoration:
                const pw.BoxDecoration(color: PdfColors.indigo50),
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            cellAlignment: pw.Alignment.centerLeft,
            headers: const [
              'Date',
              'Day',
              'Arrival',
              'Shift start',
              'Late',
              'Note',
            ],
            data: [
              for (final e in summary.entries)
                [
                  DateFormat('dd MMM').format(e.date),
                  DateHelpers.weekdayShort(e.date),
                  TimeUtils.formatTime(e.arrivalTime, use24Hour: use24),
                  TimeUtils.formatMinutesAsTime(
                    e.shiftStartMinutes,
                    use24Hour: use24,
                  ),
                  TimeUtils.formatDuration(e.lateMinutes),
                  e.note ?? '',
                ],
            ],
          ),
        ],
      ),
    );

    final bytes = await doc.save();
    final file = await _writeFileBytes(
      'late_tracker_${DateHelpers.dayKey(summary.month).substring(0, 7)}.pdf',
      bytes,
    );
    await _share(file, 'Late Tracker — ${DateHelpers.monthLabel(summary.month)}');
    return file;
  }

  pw.Widget _pdfSummaryBox(MonthlySummary s) {
    pw.Widget cell(String label, String value) => pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(label,
                  style: const pw.TextStyle(
                      fontSize: 10, color: PdfColors.grey600)),
              pw.SizedBox(height: 2),
              pw.Text(value,
                  style: pw.TextStyle(
                      fontSize: 16, fontWeight: pw.FontWeight.bold)),
            ],
          ),
        );

    return pw.Container(
      padding: const pw.EdgeInsets.all(16),
      decoration: pw.BoxDecoration(
        color: PdfColors.indigo50,
        borderRadius: pw.BorderRadius.circular(12),
      ),
      child: pw.Row(
        children: [
          cell('Total late', TimeUtils.formatDuration(s.totalLateMinutes)),
          cell('Late days', '${s.lateDays}'),
          cell('Recorded days', '${s.recordedDays}'),
          cell('Very late', '${s.veryLateDays}'),
        ],
      ),
    );
  }

  Future<File> _writeFile(String name, String contents) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$name');
    return file.writeAsString(contents);
  }

  Future<File> _writeFileBytes(String name, List<int> bytes) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$name');
    return file.writeAsBytes(bytes);
  }

  Future<void> _share(File file, String subject) async {
    await Share.shareXFiles([XFile(file.path)], subject: subject);
  }
}
