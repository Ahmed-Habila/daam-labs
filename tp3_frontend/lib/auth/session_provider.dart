import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth_api.dart';

final sessionProvider = NotifierProvider<SessionController, AuthenticatedUser?>(
  SessionController.new,
);

class SessionController extends Notifier<AuthenticatedUser?> {
  late AuthApi _authApi;

  @override
  AuthenticatedUser? build() {
    _authApi = ref.watch(authApiProvider);
    return null;
  }

  Future<void> login({required String email, required String password}) async {
    state = await _authApi.login(email: email, password: password);
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    state = await _authApi.register(
      name: name,
      email: email,
      password: password,
    );
  }

  void updateUser(AuthenticatedUser user) {
    state = user;
  }

  void logout() {
    state = null;
  }
}
