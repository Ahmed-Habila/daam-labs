import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth_api.dart';
import 'session_storage.dart';

final sessionProvider = NotifierProvider<SessionController, AuthenticatedUser?>(
  SessionController.new,
);

class SessionController extends Notifier<AuthenticatedUser?> {
  late AuthApi _authApi;
  late AuthSessionStorage _sessionStorage;

  @override
  AuthenticatedUser? build() {
    _authApi = ref.watch(authApiProvider);
    _sessionStorage = ref.watch(authSessionStorageProvider);
    return ref.watch(initialAuthenticatedUserProvider);
  }

  Future<void> login({required String email, required String password}) async {
    final user = await _authApi.login(email: email, password: password);
    await _sessionStorage.save(user);
    state = user;
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final user = await _authApi.register(
      name: name,
      email: email,
      password: password,
    );
    await _sessionStorage.save(user);
    state = user;
  }

  Future<void> updateUser(AuthenticatedUser user) async {
    await _sessionStorage.save(user);
    state = user;
  }

  Future<void> logout() async {
    final user = state;
    state = null;
    try {
      if (user != null) await _authApi.logout(token: user.token);
    } finally {
      await _sessionStorage.clear();
    }
  }
}
