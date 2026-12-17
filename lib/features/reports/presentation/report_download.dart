import 'package:flutter/material.dart';

import '../../../core/network/api_endpoints.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/services/file_download_service.dart';
import '../../../shared/widgets/mc_widgets.dart';
import '../data/repositories/report_repository.dart';

Future<String?> downloadReportFile({
  required BuildContext context,
  required ReportRepository repository,
  required FileDownloadService files,
  required String endpoint,
  required String from,
  required String to,
  required String baseName,
  required String format,
  required bool share,
  bool? keepFile,
}) async {
  var summary = false;
  var extension = format;
  while (context.mounted) {
    final name = '$baseName${summary ? '_summary' : ''}.$extension';
    try {
      final saved = await files.downloadAndOpen(
        filename: name,
        shareOnly: share || (keepFile == null && extension == 'csv'),
        keepFile: keepFile ?? false,
        download: (target) => repository.downloadReport(
          target: target,
          endpoint: endpoint,
          format: extension,
          fromDate: from,
          toDate: to,
          summary: summary,
        ),
      );
      if (!saved && context.mounted) {
        McToast.showInfo(context, 'No records to export.');
      }
      return saved ? name : null;
    } on ApiException catch (error) {
      if (!context.mounted) return null;
      if (extension != 'pdf' ||
          summary ||
          error.details is! Map ||
          error.details['code'] != 'PDF_ROW_LIMIT') {
        rethrow;
      }
      final choice = await showDialog<String>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: const Text('Large report'),
          content: Text(
            endpoint == ApiEndpoints.reportsDrivers
                ? 'Download all drivers as CSV or select fewer drivers.'
                : 'This report is too large for a detailed PDF. Get monthly totals as a PDF, download every entry as CSV, or choose a shorter period.',
          ),
          actions: [
            if (endpoint != ApiEndpoints.reportsDrivers)
              TextButton(
                onPressed: () => Navigator.pop(dialog, 'summary'),
                child: const Text('Summary PDF'),
              ),
            TextButton(
              onPressed: () => Navigator.pop(dialog, 'csv'),
              child: const Text('Detailed CSV'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: const Text('Go back'),
            ),
          ],
        ),
      );
      if (choice == null) return null;
      summary = choice == 'summary';
      extension = summary ? 'pdf' : 'csv';
    }
  }
  return null;
}
