import 'package:flutter/foundation.dart';

import '../core/auth/token_storage.dart';
import '../core/network/api_client.dart';
import '../features/auth/data/auth_repository.dart';
import '../features/auth/models/account.dart';

enum SessionStatus { checking, offline, signedOut, signedIn }

class SessionController extends ChangeNotifier {
  SessionController(this._repository, this._tokens);

  final AuthRepository _repository;
  final TokenStorage _tokens;

  SessionStatus status = SessionStatus.checking;
  Account? account;
  String language = 'en';
  ApiFailure? restoreError;

  Future<void> restore() async {
    status = SessionStatus.checking;
    restoreError = null;
    notifyListeners();
    try {
      await _tokens.load();
      if (!_tokens.hasToken) {
        await _signedOut();
        return;
      }
      _signedIn(await _repository.me());
    } on ApiFailure catch (failure) {
      if (failure.status == 401 || failure.status == 403) {
        await _signedOut();
      } else {
        _restoreFailed(failure);
      }
    } catch (_) {
      _restoreFailed(const ApiFailure(0));
    }
  }

  Future<void> signIn(String identifier, String password) async {
    final result = await _repository.signIn(identifier, password);
    await _tokens.save(result.token);
    _signedIn(result.account);
  }

  Future<void> signOut() async {
    try {
      await _repository.signOut();
    } on ApiFailure catch (error) {
      if (error.status != 401) rethrow;
    }
    await _signedOut();
  }

  Future<void> saveProfile(AccountInput input, String visibility) async {
    _signedIn(await _repository.updateProfile(input, visibility));
  }

  Future<void> changePassword(
    String old,
    String replacement,
    String confirmation,
  ) async {
    await _repository.changePassword(old, replacement, confirmation);
    await _signedOut();
  }

  Future<void> handleProtectedFailure(ApiFailure failure) async {
    if (failure.status == 401) await _signedOut();
  }

  void selectLanguage(String value) {
    if (language == value) return;
    language = value;
    notifyListeners();
  }

  void _signedIn(Account value) {
    account = value;
    language = value.language;
    status = SessionStatus.signedIn;
    notifyListeners();
  }

  Future<void> _signedOut() async {
    if (_tokens.hasToken) await _tokens.clear();
    account = null;
    status = SessionStatus.signedOut;
    notifyListeners();
  }

  void _restoreFailed(ApiFailure failure) {
    restoreError = failure;
    status = SessionStatus.offline;
    notifyListeners();
  }
}
