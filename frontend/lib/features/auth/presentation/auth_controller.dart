import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/auth_repository.dart';
import '../domain/user_model.dart';

class AuthState {
  final UserModel? user;
  final bool isLoading;
  final String? errorMessage;
  final bool isAuthenticated;
  final bool isInitialized;

  AuthState({
    this.user,
    this.isLoading = false,
    this.errorMessage,
    this.isAuthenticated = false,
    this.isInitialized = false,
  });

  AuthState copyWith({
    UserModel? user,
    bool? isLoading,
    String? errorMessage,
    bool? isAuthenticated,
    bool? isInitialized,
  }) {
    return AuthState(
      user: user ?? this.user,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage, // We reset error unless provided
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      isInitialized: isInitialized ?? this.isInitialized,
    );
  }
}

class AuthController extends StateNotifier<AuthState> {
  final AuthRepository _authRepository;

  AuthController(this._authRepository) : super(AuthState()) {
    checkAuthStatus();
  }

  Future<void> checkAuthStatus() async {
    final loggedIn = await _authRepository.isLoggedIn();
    if (loggedIn) {
      final user = await _authRepository.getCurrentUser();
      if (user != null) {
        state = AuthState(user: user, isAuthenticated: true, isInitialized: true);
        return;
      }
    }
    state = AuthState(isAuthenticated: false, isInitialized: true);
  }

  Future<bool> login(String email, String password) async {
    state = state.copyWith(isLoading: true);
    final success = await _authRepository.login(email, password);
    if (success) {
      final user = await _authRepository.getCurrentUser();
      if (user != null) {
        state = AuthState(user: user, isAuthenticated: true, isInitialized: true);
        return true;
      }
    }
    state = state.copyWith(
      isLoading: false,
      errorMessage: "Invalid email or password",
      isAuthenticated: false,
    );
    return false;
  }

  Future<bool> register(String email, String password, String firstName, String lastName) async {
    state = state.copyWith(isLoading: true);
    final success = await _authRepository.register(email, password, firstName, lastName);
    if (success) {
      state = state.copyWith(isLoading: false);
      return true; // Successfully registered, now proceed to login
    }
    state = state.copyWith(
      isLoading: false,
      errorMessage: "Registration failed. Email might be in use.",
    );
    return false;
  }

  Future<void> logout() async {
    await _authRepository.logout();
    state = AuthState(isAuthenticated: false, isInitialized: true);
  }
}

final authControllerProvider = StateNotifierProvider<AuthController, AuthState>((ref) {
  return AuthController(ref.watch(authRepositoryProvider));
});
