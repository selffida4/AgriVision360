import '../../../core/network/api_client.dart';
import '../models/account.dart';

typedef SignInResult = ({Account account, String token});

class AuthRepository {
  AuthRepository(this._api);

  final ApiClient _api;

  Future<SignInResult> signIn(String identifier, String password) async {
    final data = await _api.send(
      'POST',
      '/auth/login',
      body: {'identifier': identifier.trim(), 'password': password},
    ) as Map<String, Object?>;
    return (
      account: Account.fromJson(data['user'] as Map<String, Object?>),
      token: data['token'] as String,
    );
  }

  Future<Account> me() async {
    final data = await _api.send('GET', '/me', authenticated: true);
    return Account.fromJson(data as Map<String, Object?>);
  }

  Future<List<String>> categories() async {
    final data = await _api.send('GET', '/service-categories');
    return List<String>.unmodifiable(data as List);
  }

  Future<void> register(
    AccountInput input,
    String password,
    String confirmation,
  ) async {
    await _api.send(
      'POST',
      '/auth/register',
      body: {
        ...input.toJson(),
        'role': input.role.value,
        'password': password,
        'password_confirmation': confirmation,
      },
    );
  }

  Future<Account> updateProfile(AccountInput input, String visibility) async {
    final data = await _api.send(
      'PUT',
      '/profile',
      authenticated: true,
      body: {...input.toJson(), 'contact_visibility': visibility},
    );
    return Account.fromJson(data as Map<String, Object?>);
  }

  Future<void> signOut() async {
    await _api.send('POST', '/auth/logout', authenticated: true);
  }

  Future<void> requestRecovery(String email) async {
    await _api.send(
      'POST',
      '/auth/password/recovery',
      body: {'email': email.trim()},
    );
  }

  Future<void> changePassword(
    String current,
    String password,
    String confirmation,
  ) async {
    await _api.send(
      'POST',
      '/auth/password/change',
      authenticated: true,
      body: {
        'current_password': current,
        'password': password,
        'password_confirmation': confirmation,
      },
    );
  }
}
