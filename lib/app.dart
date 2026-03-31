import 'dart:async' show StreamSubscription;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:universal_assistant_app/home/ui/home_shell.dart' show HomeShell;

import 'core/api/api_client.dart';
import 'core/storage/token_storage.dart';
import 'features/auth/data/auth_repository.dart';
import 'features/auth/ui/login_page.dart';
import 'features/auth/ui/register_page.dart';

final tokenStorageProvider = Provider<TokenStorage>((ref) => TokenStorage());
final apiClientProvider = Provider<ApiClient>(
  (ref) => ApiClient(ref.read(tokenStorageProvider)),
);
final authRepoProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(ref.read(apiClientProvider)),
);

final authStateProvider = StateNotifierProvider<AuthController, AuthState>((
  ref,
) {
  return AuthController(
    ref.read(authRepoProvider),
    ref.read(tokenStorageProvider),
  )..init();
});

class AuthState {
  final bool isReady;
  final bool isLoggedIn;

  AuthState({required this.isReady, required this.isLoggedIn});

  AuthState copyWith({bool? isReady, bool? isLoggedIn}) => AuthState(
    isReady: isReady ?? this.isReady,
    isLoggedIn: isLoggedIn ?? this.isLoggedIn,
  );

  static AuthState initial() => AuthState(isReady: false, isLoggedIn: false);
}

class AuthController extends StateNotifier<AuthState> {
  final AuthRepository _repo;
  final TokenStorage _storage;

  AuthController(this._repo, this._storage) : super(AuthState.initial());

  Future<void> init() async {
    final token = await _storage.readToken();
    state = AuthState(
      isReady: true,
      isLoggedIn: token != null && token.isNotEmpty,
    );
  }

  Future<void> login(String email, String password) async {
    final res = await _repo.login(email, password);
    await _storage.saveToken(res.accessToken);
    state = state.copyWith(isLoggedIn: true);
  }

  Future<void> register(
    String email,
    String password,
    String displayName,
  ) async {
    final res = await _repo.register(email, password, displayName);
    await _storage.saveToken(res.accessToken);
    state = state.copyWith(isLoggedIn: true);
  }

  Future<void> logout() async {
    await _storage.clear();
    state = state.copyWith(isLoggedIn: false);
  }
}

GoRouter buildRouter(WidgetRef ref) {
  return GoRouter(
    initialLocation: '/login',
    refreshListenable: GoRouterRefreshStream(
      ref.watch(authStateProvider.notifier).stream,
    ),
    redirect: (context, state) {
      final auth = ref.read(authStateProvider);

      if (!auth.isReady) return null;

      final goingAuth =
          state.matchedLocation == '/login' ||
          state.matchedLocation == '/register';

      if (!auth.isLoggedIn && !goingAuth) return '/login';
      if (auth.isLoggedIn && goingAuth) return '/';

      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (_, __) => const LoginPage()),
      GoRoute(path: '/register', builder: (_, __) => const RegisterPage()),
      GoRoute(path: '/', builder: (_, __) => const HomeShell()),
    ],
  );
}

// helper: go_router refresh from notifier.stream
class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    _sub = stream.asBroadcastStream().listen((_) => notifyListeners());
  }
  late final StreamSubscription<dynamic> _sub;
  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}
