import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../features/notificaciones/push_view_model.dart';

/// Guarda en el almacenamiento seguro la decisión sobre el push (solo un
/// "sí" o "no"; no guarda el token del teléfono).
class SecurePushPromptStore implements PushPromptStore {
  SecurePushPromptStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const String _key = 'checklizz_push_choice';

  final FlutterSecureStorage _storage;

  @override
  Future<bool?> choice() async {
    try {
      final value = await _storage.read(key: _key);
      if (value == null) return null;
      return value == 'si';
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> saveChoice({required bool accepted}) async {
    try {
      await _storage.write(key: _key, value: accepted ? 'si' : 'no');
    } catch (_) {
      // Sin acceso al almacenamiento, se vuelve a preguntar la próxima vez.
    }
  }
}
