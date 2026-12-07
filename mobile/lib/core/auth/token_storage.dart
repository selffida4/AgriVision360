import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Holds the Sanctum bearer token for the API client (docs/07 §4:
/// core/ owns token storage).
///
/// Step 1 (Module 1) backs this class with the platform secure storage
/// (Android Keystore via flutter_secure_storage): the token persists
/// across app restarts and is never kept in plain preferences. The
/// in-memory copy exists so the API client can read the token
/// synchronously when building request headers; [load] restores it
/// from secure storage once at startup.
class TokenStorage {
  TokenStorage({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const String _tokenKey = 'sanctum_token';

  final FlutterSecureStorage _storage;

  String? _token;

  String? get token => _token;

  bool get hasToken => _token != null && _token!.isNotEmpty;

  /// Restore the persisted token into memory. Called once during
  /// session restore; a storage failure simply leaves the app signed
  /// out.
  Future<void> load() async {
    _token = await _storage.read(key: _tokenKey);
  }

  Future<void> save(String token) async {
    await _storage.write(key: _tokenKey, value: token);
    _token = token;
  }

  Future<void> clear() async {
    _token = null;
    await _storage.delete(key: _tokenKey);
  }
}
