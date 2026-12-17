import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

/// Saves downloaded PDF/CSV payloads locally and opens or shares them natively.
class FileDownloadService {
  const FileDownloadService();

  Future<Uint8List> buildQrCardPngBytes({
    required String qrData,
    required String title,
    String? subtitle,
  }) async {
    const double width = 600;
    const double height = 720;
    const double qrSize = 460;

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    // Solid white card background so QR remains scannable in dark-mode viewers.
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, width, height),
      Paint()..color = const Color(0xFFFFFFFF),
    );

    final qrPainter = QrPainter(
      data: qrData,
      version: QrVersions.auto,
      gapless: true,
      eyeStyle: const QrEyeStyle(
        eyeShape: QrEyeShape.square,
        color: Color(0xFF071B33),
      ),
      dataModuleStyle: const QrDataModuleStyle(
        dataModuleShape: QrDataModuleShape.square,
        color: Color(0xFF071B33),
      ),
    );

    canvas.save();
    canvas.translate((width - qrSize) / 2, 52);
    qrPainter.paint(canvas, const Size(qrSize, qrSize));
    canvas.restore();

    final titlePainter = TextPainter(
      text: TextSpan(
        text: title,
        style: const TextStyle(
          color: Color(0xFF071B33),
          fontSize: 30,
          fontWeight: FontWeight.w700,
        ),
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
      maxLines: 2,
      ellipsis: '...',
    )..layout(maxWidth: width - 64);

    titlePainter.paint(
      canvas,
      Offset((width - titlePainter.width) / 2, 540),
    );

    if (subtitle != null && subtitle.trim().isNotEmpty) {
      final subPainter = TextPainter(
        text: TextSpan(
          text: subtitle.trim(),
          style: const TextStyle(
            color: Color(0xFF4A5568),
            fontSize: 22,
            fontWeight: FontWeight.w500,
          ),
        ),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
        maxLines: 1,
        ellipsis: '...',
      )..layout(maxWidth: width - 64);

      subPainter.paint(
        canvas,
        Offset(
          (width - subPainter.width) / 2,
          548 + titlePainter.height + 8,
        ),
      );
    }

    final picture = recorder.endRecording();
    final image = await picture.toImage(width.toInt(), height.toInt());
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    if (byteData == null) {
      throw StateError('Unable to encode QR image');
    }
    return byteData.buffer.asUint8List();
  }

  Future<String> shareQrCardImage({
    required String qrData,
    required String title,
    String? subtitle,
    required String filename,
    required String shareText,
  }) async {
    final pngBytes = await buildQrCardPngBytes(
      qrData: qrData,
      title: title,
      subtitle: subtitle,
    );
    final safeName = filename.replaceAll(RegExp(r'[^\w.\-]+'), '_');
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}${Platform.pathSeparator}$safeName');
    await file.writeAsBytes(pngBytes, flush: true);

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'image/png')],
        text: shareText,
        subject: title,
      ),
    );
    return file.path;
  }

  Future<String> saveAndOpenBytes({
    required Uint8List bytes,
    required String filename,
    bool shareOnly = false,
    bool keepFile = false,
  }) async {
    final safeName = filename.replaceAll(RegExp(r'[^\w.\-]+'), '_');
    final dir = keepFile
        ? await getApplicationDocumentsDirectory()
        : await getTemporaryDirectory();
    final file = File('${dir.path}${Platform.pathSeparator}$safeName');
    await file.writeAsBytes(bytes, flush: true);

    return _present(file, safeName, shareOnly);
  }

  Future<bool> downloadAndOpen({
    required String filename,
    required Future<void> Function(String) download,
    bool shareOnly = false,
    bool keepFile = false,
  }) async {
    final name = filename.replaceAll(RegExp(r'[^a-zA-Z0-9_.-]+'), '_');
    final dir = keepFile
        ? await getApplicationDocumentsDirectory()
        : await getTemporaryDirectory();
    final target = File('${dir.path}${Platform.pathSeparator}$name');
    final partial = File('${target.path}.${DateTime.now().microsecondsSinceEpoch}.part');
    try {
      await download(partial.path);
      if (await partial.length() == 0) return false;
      await partial.rename(target.path);
    } finally {
      if (await partial.exists()) await partial.delete();
    }
    await _present(target, name, shareOnly);
    return true;
  }

  Future<String> _present(File file, String safeName, bool shareOnly) async {
    if (shareOnly) {
      await SharePlus.instance.share(
        ShareParams(files: [XFile(file.path)], text: safeName),
      );
      return file.path;
    }

    final result = await OpenFilex.open(file.path);
    if (result.type != ResultType.done) {
      await SharePlus.instance.share(
        ShareParams(files: [XFile(file.path)], text: safeName),
      );
    }
    return file.path;
  }

  Future<String> saveAndShareCsv({
    required String csvContent,
    required String filename,
  }) async {
    final bytes = Uint8List.fromList(utf8.encode(csvContent));
    return saveAndOpenBytes(bytes: bytes, filename: filename, shareOnly: true);
  }
}

final fileDownloadServiceProvider = Provider<FileDownloadService>(
  (ref) => const FileDownloadService(),
);
