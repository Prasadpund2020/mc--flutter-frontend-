import 'package:monthly_cards/core/storage/secure_storage_service.dart';

class MemoryOperationStore extends SecureStorageService {
  final pending = <String, String>{};
  @override
  Future<String?> pendingSave(String key) async => pending[key];
  @override
  Future<void> storePendingSave(String key, String? value) async {
    if (value == null) {
      pending.remove(key);
    } else {
      pending[key] = value;
    }
  }
}
