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
    this.generation,
  });

  final AuthStatus status;
  final AppUserRole role;
  final String displayName;
  final AuthUser? user;
  final VendorUsageSummary? usage;
  final Object? generation;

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
      generation: generation,
    );
  }
}

class SessionNotifier extends Notifier<SessionState> {
  @override
  SessionState build() {
    return const SessionState(status: AuthStatus.unauthenticated);
  }

  // Retire the old interceptor before the first asynchronous storage write.
  Object _credentialEpoch = Object();
  Object get credentialEpoch => _credentialEpoch;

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
          generation: Object(),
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

    _credentialEpoch = Object();
    await storage.setRememberMe(rememberMe);
    await storage.saveTokens(
      accessToken: session.accessToken,
      refreshToken: session.refreshToken,
    );
    await prefs.saveUserSnapshot(session.user.toJson());

    state = SessionState(
      generation: Object(),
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
    state = state.copyWith(user: user, role: user.role, displayName: user.name);
  }

  void markAuthenticated({
    required AppUserRole role,
    String displayName = 'Monthly Cards',
  }) {
    state = SessionState(
      generation: Object(),
      status: AuthStatus.authenticated,
      role: role,
      displayName: displayName,
    );
  }

  Future<void>? _signingOut;

  Future<void> markUnauthenticated() {
    // Expiry and explicit logout may arrive together. Once signed out, the
    // public client must keep its current epoch for login and registration.
    if (!state.isAuthenticated) return Future.value();
    return _signingOut ??= _clearSession().whenComplete(() {
      _signingOut = null;
    });
  }

  Future<void> _clearSession() async {
    _credentialEpoch = Object();
    try {
      await Future.wait([
        ref.read(secureStorageProvider).clearTokens(),
        ref.read(localPrefsProvider).clearUserSnapshot(),
      ]);
    } finally {
      if (ref.mounted) {
        state = const SessionState(status: AuthStatus.unauthenticated);
      }
    }
  }
}

final sessionProvider = NotifierProvider<SessionNotifier, SessionState>(
  SessionNotifier.new,
);

/// Changes only at an account boundary, never on a profile or usage update.
final sessionKeyProvider = Provider(
  (ref) => ref.watch(
    sessionProvider.select((s) => (s.status, s.role, s.user?.id, s.generation)),
  ),
);
