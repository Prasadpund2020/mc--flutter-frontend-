import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/storage/local_prefs_service.dart';
import '../../core/storage/secure_storage_service.dart';
import '../../features/auth/data/models/auth_models.dart';

enum AppUserRole { vendor, driver, customer }

enum AuthStatus { unknown, unauthenticated, authenticated }

/// Reactive authentication & role state driving `GoRouter` guards and drawer badges.
class SessionState {
  const SessionState({
    required this.status,
    this.role = AppUserRole.vendor,
    this.displayName = 'Monthly Cards',
    this.user,
    this.usage,
  });

  final AuthStatus status;
  final AppUserRole role;
  final String displayName;
  final AuthUser? user;
  final VendorUsageSummary? usage;

  bool get isAuthenticated => status == AuthStatus.authenticated;

  SessionState copyWith({
    AuthStatus? status,
    AppUserRole? role,
    String? displayName,
    AuthUser? user,
    VendorUsageSummary? usage,
  }) {
    return SessionState(
      status: status ?? this.status,
      role: role ?? this.role,
      displayName: displayName ?? this.displayName,
      user: user ?? this.user,
      usage: usage ?? this.usage,
    );
  }
}

class SessionNotifier extends Notifier<SessionState> {
  @override
  SessionState build() {
    return const SessionState(status: AuthStatus.unauthenticated);
  }

  /// Hydrates session from encrypted storage + cached user snapshot on startup.
  Future<void> hydrate() async {
    final storage = ref.read(secureStorageProvider);
    final prefs = ref.read(localPrefsProvider);
    final rememberMe = await storage.getRememberMe();
    final token = await storage.getAccessToken();

    if (rememberMe && token != null && token.isNotEmpty) {
      final snapshot = prefs.getUserSnapshot();
      if (snapshot != null) {
        final user = AuthUser.fromJson(snapshot);
        state = SessionState(
          status: AuthStatus.authenticated,
          role: user.role,
          displayName: user.name,
          user: user,
        );
        return;
      }
    } else if (!rememberMe && token != null && token.isNotEmpty) {
      await storage.clearTokens();
      await prefs.clearUserSnapshot();
    }

    state = const SessionState(status: AuthStatus.unauthenticated);
  }

  Future<void> establishSession({
    required AuthSessionResult session,
    required bool rememberMe,
  }) async {
    final storage = ref.read(secureStorageProvider);
    final prefs = ref.read(localPrefsProvider);

    await storage.setRememberMe(rememberMe);
    await storage.saveTokens(
      accessToken: session.accessToken,
      refreshToken: session.refreshToken,
    );
    await prefs.saveUserSnapshot(session.user.toJson());

    state = SessionState(
      status: AuthStatus.authenticated,
      role: session.user.role,
      displayName: session.user.name,
      user: session.user,
    );
  }

  void updateUsage(VendorUsageSummary usage) {
    if (!state.isAuthenticated) return;
    state = state.copyWith(usage: usage);
  }

  void updateUser(AuthUser user) {
    if (!state.isAuthenticated) return;
    ref.read(localPrefsProvider).saveUserSnapshot(user.toJson());
    state = state.copyWith(
      user: user,
      role: user.role,
      displayName: user.name,
    );
  }

  void markAuthenticated({
    required AppUserRole role,
    String displayName = 'Monthly Cards',
  }) {
    state = SessionState(
      status: AuthStatus.authenticated,
      role: role,
      displayName: displayName,
    );
  }

  Future<void> markUnauthenticated() async {
    await ref.read(secureStorageProvider).clearTokens();
    await ref.read(localPrefsProvider).clearUserSnapshot();
    state = const SessionState(status: AuthStatus.unauthenticated);
  }
}

final sessionProvider = NotifierProvider<SessionNotifier, SessionState>(
  SessionNotifier.new,
);
