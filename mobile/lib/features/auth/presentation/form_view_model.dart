import 'package:flutter/foundation.dart';

import '../../../core/network/api_client.dart';
import '../../../app/session_controller.dart';
import '../data/auth_repository.dart';
import '../models/account.dart';

class FormViewModel extends ChangeNotifier {
  FormViewModel(this._session, this._auth);

  final SessionController _session;
  final AuthRepository _auth;
  bool busy = false;
  bool loadingCategories = false;
  List<String>? categories;
  ApiFailure? failure;
  ApiFailure? categoryError;
  bool _disposed = false;

  void clearFailure() {
    if (failure == null) return;
    failure = null;
    _notify();
  }

  Future<void> loadCategories() async {
    if (loadingCategories) return;
    loadingCategories = true;
    categoryError = null;
    _notify();
    try {
      categories = await _auth.categories();
    } on ApiFailure catch (error) {
      categoryError = error;
    } catch (_) {
      categoryError = const ApiFailure(0);
    } finally {
      loadingCategories = false;
      _notify();
    }
  }

  Future<bool> signIn(String identifier, String password) =>
      _submit(() => _session.signIn(identifier, password));

  Future<bool> register(
    AccountInput input,
    String password,
    String confirmation,
  ) => _submit(() => _auth.register(input, password, confirmation));

  Future<bool> recover(String email) =>
      _submit(() => _auth.requestRecovery(email));

  Future<bool> save(AccountInput input, String visibility) =>
      _submit(() => _session.saveProfile(input, visibility), protected: true);

  Future<bool> changePassword(
    String old,
    String password,
    String confirmation,
  ) => _submit(
    () => _session.changePassword(old, password, confirmation),
    protected: true,
  );

  Future<bool> signOut() => _submit(_session.signOut, protected: true);

  Future<bool> _submit(
    Future<void> Function() operation, {
    bool protected = false,
  }) async {
    if (busy) return false;
    busy = true;
    failure = null;
    _notify();
    try {
      await operation();
      return true;
    } on ApiFailure catch (error) {
      failure = error;
      if (protected) await _session.handleProtectedFailure(error);
      return false;
    } catch (_) {
      failure = const ApiFailure(0);
      return false;
    } finally {
      busy = false;
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
