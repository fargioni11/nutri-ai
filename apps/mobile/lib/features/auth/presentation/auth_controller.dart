import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/app_failure.dart';
import '../data/auth_providers.dart';
import '../domain/auth_repository.dart';
import '../domain/user.dart';

sealed class AuthState {
  const AuthState();
}

class AuthRestoring extends AuthState {
  const AuthRestoring();
}

class AuthSignedOut extends AuthState {
  const AuthSignedOut({this.sessionExpired = false});

  final bool sessionExpired;
}

class AuthSignedIn extends AuthState {
  const AuthSignedIn(this.user);

  final User user;
}

class AuthController extends Notifier<AuthState> {
  AuthRepository get _repo => ref.read(authRepositoryProvider);

  @override
  AuthState build() {
    final repo = ref.watch(authRepositoryProvider);
    final sub = repo.sessionExpired.listen((_) {
      if (state is AuthSignedIn) {
        state = const AuthSignedOut(sessionExpired: true);
      }
    });
    ref.onDispose(sub.cancel);
    unawaited(_restore(repo));
    return const AuthRestoring();
  }

  Future<void> _restore(AuthRepository repo) async {
    final user = await repo.restoreSession();
    if (!ref.mounted) return;
    state = user == null ? const AuthSignedOut() : AuthSignedIn(user);
    if (user != null) unawaited(refreshUser());
  }

  Future<void> login({required String email, required String password}) async {
    final user = await _repo.login(email: email, password: password);
    state = AuthSignedIn(user);
  }

  Future<void> register(RegisterInput input) async {
    final user = await _repo.register(input);
    state = AuthSignedIn(user);
  }

  /// Re-reads the current user; silently keeps the cached one when offline.
  Future<void> refreshUser() async {
    try {
      final user = await _repo.refreshCurrentUser();
      if (ref.mounted && state is AuthSignedIn) state = AuthSignedIn(user);
    } on AppFailure {
      // Offline or session expired (handled by the sessionExpired stream).
    }
  }

  /// Called after the profile was saved successfully.
  Future<void> completeOnboarding() async {
    final current = state;
    if (current is! AuthSignedIn) return;
    try {
      final user = await _repo.refreshCurrentUser();
      state = AuthSignedIn(user);
    } on AppFailure {
      state = AuthSignedIn(current.user.copyWith(onboardingCompleted: true));
    }
  }

  Future<void> logout() async {
    await _repo.logout();
    state = const AuthSignedOut();
  }

  Future<void> deleteAccount() async {
    await _repo.deleteAccount();
    state = const AuthSignedOut();
  }
}

final authControllerProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);
