import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

/// Launches native phone dialer, WhatsApp, email, and external browser URLs.
class LauncherService {
  const LauncherService();

  Future<bool> callPhone(String phoneNumber) async {
    final cleaned = phoneNumber.replaceAll(RegExp(r'[^\d+]'), '');
    final uri = Uri(scheme: 'tel', path: cleaned);
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<bool> openWhatsApp({
    required String phoneDigits,
    String? message,
  }) async {
    final digits = phoneDigits.replaceAll(RegExp(r'\D'), '');
    final textParam = message != null && message.isNotEmpty
        ? '&text=${Uri.encodeComponent(message)}'
        : '';
    final appUri = Uri.parse('whatsapp://send?phone=$digits$textParam');
    if (await canLaunchUrl(appUri)) {
      return launchUrl(appUri, mode: LaunchMode.externalApplication);
    }
    return false;
  }

  Future<bool> sendEmail({
    required String toEmail,
    String? subject,
    String? body,
  }) async {
    final uri = Uri(
      scheme: 'mailto',
      path: toEmail,
      queryParameters: {
        'subject': ?subject,
        'body': ?body,
      },
    );
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<bool> openExternalUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return false;
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<bool> launchUpiUri(String upiUri) async {
    final uri = Uri.tryParse(upiUri.trim());
    if (uri == null || uri.scheme.toLowerCase() != 'upi') return false;
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

final launcherServiceProvider = Provider<LauncherService>(
  (ref) => const LauncherService(),
);
