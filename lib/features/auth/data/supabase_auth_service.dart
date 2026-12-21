import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/server_status.dart';
import '../domain/auth_service.dart';

/// The only file in the app allowed to reference `supabase_flutter`.
///
/// Its whole job is translating the SDK's surface into [AuthUser] /
/// [AuthFailure] so nothing downstream — controllers, widgets, tests — has
/// to know which backend is behind the seam.
class SupabaseAuthService implements AuthService {
  SupabaseAuthService(this._client, {this.redirectTo}) {
    // Listens from construction, for the life of the app: the reset link can
    // arrive at any point after the SDK starts, and the service is a
    // keep-alive provider read on the first frame, so nothing is missed.
    _recoverySubscription = _auth.onAuthStateChange.listen((state) {
      switch (state.event) {
        case sb.AuthChangeEvent.passwordRecovery:
          _recoveryPending = true;
          _recoveryRequests.add(null);
        case sb.AuthChangeEvent.signedOut:
          _recoveryPending = false;
        default:
          break;
      }
    });
  }

  final sb.SupabaseClient _client;

  late final StreamSubscription<sb.AuthState> _recoverySubscription;
  final StreamController<void> _recoveryRequests =
      StreamController<void>.broadcast();
  bool _recoveryPending = false;

  /// Stops listening. The provider that owns this is keep-alive, so this is
  /// for tests and hot restarts rather than normal operation.
  Future<void> dispose() async {
    await _recoverySubscription.cancel();
    await _recoveryRequests.close();
  }

  /// Deep link that confirmation and password-reset mails send the user back
  /// to. One value for both: they are the same journey — leave the app, tap
  /// a link in a mail client, come back signed in.
  ///
  /// Null on platforms with no URL scheme registered (and in tests), in which
  /// case Supabase falls back to the project's Site URL. That degrades to the
  /// old behaviour rather than failing: the confirmation itself happens on
  /// Supabase's side before the redirect is ever followed, so the account is
  /// confirmed either way — the user just lands on a dead page instead of
  /// back in the app.
  final String? redirectTo;

  sb.GoTrueClient get _auth => _client.auth;

  @override
  bool get isAvailable => true;

  @override
  AuthUser? get currentUser => _toAuthUser(_auth.currentUser);

  @override
  Stream<AuthUser?> authStateChanges() =>
      _auth.onAuthStateChange.map((state) => _toAuthUser(state.session?.user));

  @override
  Future<SignUpOutcome> signUp({
    required String email,
    required String password,
  }) {
    return _guard(() async {
      final sb.AuthResponse response = await _auth.signUp(
        email: email.trim(),
        password: password,
        emailRedirectTo: redirectTo,
      );
      // A null session with a non-null user means the project requires
      // email confirmation: the account exists but nobody is signed in yet.
      // Reporting this as success would strand the user on a screen that
      // thinks they're logged in.
      return response.session == null
          ? SignUpOutcome.confirmationEmailSent
          : SignUpOutcome.signedIn;
    });
  }

  @override
  Future<AuthUser> signIn({
    required String email,
    required String password,
  }) {
    return _guard(() async {
      final sb.AuthResponse response = await _auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      final AuthUser? user = _toAuthUser(response.user);
      if (user == null) {
        throw const AuthFailure(AuthFailureKind.unknown,
            detail: 'Sign-in returned no user.');
      }
      return user;
    });
  }

  @override
  Future<void> signOut() {
    // Scoped to this device: signing out on a phone shouldn't kill the
    // session on a tablet the user left signed in.
    return _guard(() => _auth.signOut(scope: sb.SignOutScope.local));
  }

  @override
  Future<void> deleteAccount() {
    return _guard(() async {
      await _client.rpc<void>('delete_my_account');
      // The server deletes the session's user. Explicitly clear the local
      // session as well so the UI never retains a stale authenticated state.
      //
      // Past this point the deletion has happened, so nothing may report it
      // as failed. gotrue clears the local session *before* its network
      // logout call and only then rethrows that call's errors (it already
      // ignores the 401/403/404 a deleted user produces); anything else —
      // a dropped connection, a 5xx — is logged and swallowed rather than
      // telling the user a completed deletion failed.
      try {
        await _auth.signOut(scope: sb.SignOutScope.local);
      } on Object catch (error) {
        _log(error);
      }
    });
  }

  @override
  Future<void> sendPasswordReset(String email) {
    return _guard(
      () => _auth.resetPasswordForEmail(
        email.trim(),
        redirectTo: redirectTo,
      ),
    );
  }

  @override
  bool get isPasswordRecoveryPending => _recoveryPending;

  @override
  Stream<void> passwordRecoveryRequests() => _recoveryRequests.stream;

  @override
  Future<void> updatePassword(String newPassword) {
    return _guard(() async {
      // The reset link's session is the only authority to change a password
      // without knowing the old one. If it is gone (already used, expired,
      // signed out), say so rather than surfacing the SDK's missing-session
      // error as "something went wrong".
      if (_auth.currentSession == null) {
        throw const AuthFailure(AuthFailureKind.recoveryExpired);
      }
      await _auth.updateUser(sb.UserAttributes(password: newPassword));
      _recoveryPending = false;
    });
  }

  static AuthUser? _toAuthUser(sb.User? user) {
    if (user == null) return null;
    return AuthUser(
      id: user.id,
      email: user.email ?? '',
      isEmailConfirmed: user.emailConfirmedAt != null,
    );
  }

  /// Runs [action], mapping every failure mode onto [AuthFailure].
  ///
  /// Nothing may escape this: an unmapped exception reaching the UI is the
  /// difference between "check your connection" and a red error screen
  /// mid-workout.
  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on AuthFailure {
      rethrow;
    } on sb.AuthException catch (error) {
      // gotrue funnels *every* transport failure into
      // AuthRetryableFetchException — a paused project, an unresolvable
      // host, a TLS error and a CORS rejection all arrive identically. The
      // user-facing message has to stay generic, but swallowing the
      // underlying text entirely leaves nothing to debug from, so log it.
      _log(error);
      // Transport failures don't need a separate branch: gotrue's fetch
      // layer catches everything the socket throws and re-raises it as
      // AuthRetryableFetchException, which `_kindOf` maps to `offline`.
      // Catching `dart:io`'s SocketException here would be both redundant
      // and fatal to the web build (ADR-6) — the import alone breaks it.
      throw AuthFailure(_kindOf(error), detail: error.message);
    } on sb.PostgrestException catch (error) {
      // Account deletion is a database call, not an auth one.
      _log(error);
      throw AuthFailure(
        isServerFault(error.code)
            ? AuthFailureKind.serverUnavailable
            : AuthFailureKind.unknown,
        detail: error.message,
      );
    } on TimeoutException catch (error) {
      _log(error);
      throw AuthFailure(AuthFailureKind.offline, detail: error.message);
    } on Object catch (error) {
      _log(error);
      throw AuthFailure(AuthFailureKind.unknown, detail: error.toString());
    }
  }

  /// Debug-only. Auth errors can carry an email address, so this must never
  /// reach a release log.
  static void _log(Object error) {
    if (kDebugMode) debugPrint('[auth] $error');
  }

  static AuthFailureKind _kindOf(sb.AuthException error) {
    // Thrown for DNS failures, refused connections and timeouts, with no
    // status, and for any HTTP 5xx, with the status.
    if (error is sb.AuthRetryableFetchException) {
      return isServerFault(error.statusCode)
          ? AuthFailureKind.serverUnavailable
          : AuthFailureKind.offline;
    }
    if (error is sb.AuthWeakPasswordException) {
      return AuthFailureKind.weakPassword;
    }
    if (error is sb.AuthSessionMissingException) {
      return AuthFailureKind.recoveryExpired;
    }
    // Matched on the wire code rather than the SDK's `ErrorCode` enum: the
    // enum omits `invalid_credentials`, which is the single most common
    // failure there is.
    return switch (error.code) {
      'invalid_credentials' ||
      'user_not_found' =>
        AuthFailureKind.wrongCredentials,
      'email_exists' ||
      'user_already_exists' =>
        AuthFailureKind.emailAlreadyRegistered,
      'weak_password' => AuthFailureKind.weakPassword,
      'same_password' => AuthFailureKind.samePassword,
      'session_not_found' ||
      'session_expired' ||
      'refresh_token_not_found' ||
      'refresh_token_already_used' =>
        AuthFailureKind.recoveryExpired,
      'email_not_confirmed' => AuthFailureKind.emailNotConfirmed,
      // Supabase blocks certain domains outright, so a perfectly well-formed
      // address can still be refused. Without this the user gets a generic
      // "something went wrong" and no idea which field to change.
      'email_address_invalid' => AuthFailureKind.emailRejected,
      'signup_disabled' ||
      'email_provider_disabled' =>
        AuthFailureKind.signUpDisabled,
      'over_request_rate_limit' ||
      'over_email_send_rate_limit' =>
        AuthFailureKind.rateLimited,
      'request_timeout' => AuthFailureKind.offline,
      _ => AuthFailureKind.unknown,
    };
  }
}
