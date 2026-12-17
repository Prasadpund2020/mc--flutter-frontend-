import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/config/app_config.dart';
import '../../app/router/session_notifier.dart';
import '../network/api_client.dart';
import '../network/api_exception.dart';
import '../storage/secure_storage_service.dart';
import 'data_changes.dart';

typedef JsonMap = Map<String, dynamic>;

class SavePending implements Exception {
  const SavePending({this.submitted = true});
  final bool submitted;
}

enum SavePhase { pending, checking, confirmed, rejected }

typedef SaveNotice = ({SavePhase phase, JsonMap body, String? error});

final pendingSaveProvider = Provider<PendingSave?>((ref) {
  ref.watch(sessionKeyProvider);
  final session = ref.read(sessionProvider);
  if (!session.isAuthenticated || session.role == AppUserRole.customer) {
    return null;
  }
  final user = session.user;
  final scope = [
    AppConfig.apiBaseUrl,
    session.role.name,
    user?.vendorId,
    user?.driverId,
    user?.id,
  ];
  final key = 'mc_save_${base64Url.encode(utf8.encode(jsonEncode(scope)))}';
  final queue = PendingSave(
    ref.watch(apiClientProvider),
    ref.watch(secureStorageProvider),
    key,
    (body) {
      ref.invalidate(
        changeProvider(
          body.containsKey('card') ? Change.delivery : Change.payment,
        ),
      );
    },
  );
  ref.onDispose(queue.dispose);
  return queue;
});

/// A single durable operation per signed-in account. Only an explicit retry
/// can resend the frozen request. Startup and reconnect only read its status.
class PendingSave extends ValueNotifier<SaveNotice?> {
  PendingSave(this.client, this.storage, this.key, this.onRecovered)
    : super(null);
  final ApiClient client;
  final SecureStorageService storage;
  final String key;
  final void Function(JsonMap) onRecovered;
  bool _busy = false;
  bool _disposed = false;
  String _path(String id) => '/payments/operations/$id';

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<JsonMap?> _read() async {
    final raw = await storage.pendingSave(key);
    if (_disposed) throw const SavePending();
    return raw == null ? null : jsonDecode(raw) as JsonMap;
  }

  Future<JsonMap?> _status(String id) async {
    try {
      return (await client.get<JsonMap?>(
        _path(id),
        parser: (data) => (data as JsonMap)['result'] as JsonMap?,
      )).data;
    } catch (_) {
      return null;
    }
  }

  void _show(JsonMap body, SavePhase phase, [String? error]) {
    if (!_disposed) value = (body: body, phase: phase, error: error);
  }

  Future<JsonMap> submit(JsonMap body) async {
    if (_busy || _disposed) throw const SavePending(submitted: false);
    _busy = true;
    try {
      final previous = await _read();
      if (previous != null) {
        _show(previous['body'] as JsonMap, SavePhase.pending);
        throw const SavePending(submitted: false);
      }
      final random = Random.secure();
      final id = List.generate(
        16,
        (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
      ).join();
      await storage.storePendingSave(key, jsonEncode({'id': id, 'body': body}));
      return await _send(id, body);
    } finally {
      _busy = false;
    }
  }

  Future<JsonMap> _send(String id, JsonMap body) async {
    if (_disposed) throw const SavePending();
    JsonMap? result;
    try {
      result = (await client.post<JsonMap>(
        _path(id),
        data: body,
        parser: (data) => (data as JsonMap)['result'] as JsonMap,
      )).data;
    } catch (error) {
      if (_disposed) throw const SavePending();
      if (error is ApiException &&
          [400, 403, 404, 409, 422].contains(error.statusCode)) {
        await storage.storePendingSave(key, null);
        rethrow;
      }
      result = await _status(id);
    }
    if (_disposed) throw const SavePending();
    if (result == null) {
      _show(body, SavePhase.pending);
      throw const SavePending();
    }
    return _finish(body, result);
  }

  Future<JsonMap> _finish(JsonMap body, JsonMap result) async {
    if (_disposed) throw const SavePending();
    for (final kind in body.keys) {
      final row = result[kind];
      final awaitingVendor =
          kind == 'payment' &&
          row is Map &&
          row['status'] == 'pending' &&
          row['requestId'] != null;
      if (!awaitingVendor && (row is! Map || row['${kind}Id'] == null)) {
        _show(body, SavePhase.pending);
        throw const SavePending();
      }
    }
    try {
      await storage.storePendingSave(key, null);
    } catch (_) {
      _show(body, SavePhase.pending);
      throw const SavePending();
    }
    return result;
  }

  Future<void> recover({bool retry = false}) async {
    if (_busy || _disposed) return;
    _busy = true;
    JsonMap? body;
    try {
      final saved = await _read();
      if (saved == null) return;
      body = saved['body'] as JsonMap;
      final id = saved['id'] as String;
      _show(body, SavePhase.checking);
      if (retry) {
        await _send(id, body);
      } else {
        final result = await _status(id);
        if (result == null) {
          _show(body, SavePhase.pending);
          return;
        }
        await _finish(body, result);
      }
      if (!_disposed) {
        onRecovered(body);
        _show(body, SavePhase.confirmed);
      }
    } on ApiException catch (error) {
      if (body != null) _show(body, SavePhase.rejected, error.message);
    } catch (_) {
      if (body != null) _show(body, SavePhase.pending);
    } finally {
      _busy = false;
    }
  }
}
