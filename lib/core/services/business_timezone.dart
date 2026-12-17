import 'package:flutter/services.dart';

class BusinessTimezone {
  static const _channel = MethodChannel('monthly_cards/timezone');

  static bool _valid(String zone) =>
      zone.length <= 64 && (zone == 'UTC' || zone.contains('/'));

  static Future<String?> current() async {
    try {
      final zone = await _channel
          .invokeMethod<String>('current')
          .timeout(const Duration(seconds: 1));
      return zone != null && _valid(zone) ? zone : null;
    } on Exception {
      // Older app shells and unsupported platforms use the server fallback.
      return null;
    }
  }

  static Future<List<String>> available(String current) async {
    final zones = {current, 'UTC'};
    try {
      final names = await _channel
          .invokeListMethod<String>('zones')
          .timeout(const Duration(seconds: 2));
      zones.addAll((names ?? const <String>[]).where(_valid));
    } on Exception {
      // Keep the saved zone available offline.
    }
    return zones.toList()..sort();
  }
}
