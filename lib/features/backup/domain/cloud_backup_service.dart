/// Account-tied backup of the whole local database.
///
/// **Temporary, and deliberately not what ADR-8 describes.** ADR-8 says
/// workouts "are never uploaded" and an account "carries identity only".
/// That is still the intended end state for the *free* tier — see TODO.md's
/// Roadmap Phase 5, which replaces this with real per-table sync and
/// amends ADR-8 properly. This exists so a handful of testers can
/// reinstall the app, sign in, and get their history back, which
/// `flutter run` on a phone otherwise makes impossible without exporting
/// a file by hand first.
///
/// It is backup/restore, not sync. There is no merge, no conflict rule,
/// and no background upload: one slot per account, last write wins, and
/// restoring replaces what is on the device. Anything cleverer is Phase 5
/// work and should not be smuggled in here.
library;

/// Largest stored payload (gzipped, then base64) one account may hold.
///
/// Must match the `backups_payload_size` check constraint in
/// `docs/cloud_backup_setup.sql`, which is the real limit: the anon key ships
/// in the APK and sign-up is open, so the client cannot be trusted to enforce
/// it. The client checks too only so an oversized backup fails before it is
/// uploaded rather than after. A year of hard training is ~40KB compressed,
/// so 5 MiB is decades of headroom.
const int kMaxBackupPayloadBytes = 5 * 1024 * 1024;

/// Largest export envelope a downloaded backup may decompress to.
///
/// Guards against a payload that is small on the wire but expands to
/// exhaust memory (a "gzip bomb"). ~1.4MB of JSON per year of training.
const int kMaxBackupDecodedBytes = 64 * 1024 * 1024;

/// Why a cloud backup call failed.
///
/// Mirrors `AuthFailureKind`: implementations translate transport and
/// vendor errors into these, so no caller ever sees a Supabase type.
enum CloudBackupFailureKind {
  /// Signed out, or the session expired.
  notSignedIn,

  /// This build has no Supabase credentials.
  notConfigured,

  /// The `backups` table is missing, or row-level security rejected the
  /// call. Almost always the one-time SQL in `docs/cloud_backup_setup.sql`
  /// not having been run against the project.
  notProvisioned,

  /// No backup has ever been uploaded for this account.
  noBackupYet,

  /// Network unreachable.
  offline,

  /// The server was reached and answered with a fault (HTTP 5xx).
  serverUnavailable,

  /// The stored backup could not be decoded, or came from an incompatible
  /// database schema.
  corrupt,

  /// The local profile is still linked to a *different* account than the
  /// one currently signed in — e.g. a deep link (email confirmation)
  /// authenticated a different account than the one the interactive
  /// sign-in/sign-up flow would have checked. Uploading now would write
  /// this device's data into the newly-active account's backup slot, which
  /// may not be who that data actually belongs to. Refused rather than
  /// silently proceeding; the fix is to sign out and back in through the
  /// normal flow, which resolves the conflict explicitly.
  accountMismatch,

  /// The signed-in account changed (sign-out, or a deep link signing in
  /// someone else) while a backup or restore was running. The operation is
  /// bound to the account it started with, so it stopped before writing
  /// anything: an upload never reaches another account's slot, and a
  /// restore never applies one account's backup under another.
  accountChanged,

  /// The compressed backup exceeds [kMaxBackupPayloadBytes]. The user can
  /// still export to a file, which has no such limit.
  tooLarge,

  unknown,
}

/// A failed cloud backup call.
class CloudBackupFailure implements Exception {
  const CloudBackupFailure(this.kind, {this.detail});

  final CloudBackupFailureKind kind;

  /// The backend's own message, kept for logs, never shown verbatim. The
  /// user-facing wording comes from `CloudBackupFailureL10n.messageFor` in
  /// the presentation layer, which is where the translations live.
  final String? detail;

  @override
  String toString() => 'CloudBackupFailure(${kind.name}'
      '${detail == null ? '' : ': $detail'})';
}

/// What is stored in the account's single backup slot.
class CloudBackupInfo {
  const CloudBackupInfo({
    required this.updatedAt,
    required this.sizeBytes,
    required this.appVersion,
    required this.dbSchemaVersion,
    this.previous,
  });

  final DateTime updatedAt;

  /// Size of the stored payload, for the "last backed up" line. Compressed,
  /// so it reads much smaller than the export file the user would get from
  /// Settings — that is expected, not a bug.
  final int sizeBytes;

  final String appVersion;

  /// Schema the backup was written against. A restore into a different
  /// schema is refused by `DataExportService.applyImport`, so surfacing it
  /// early lets the UI explain rather than throw.
  final int dbSchemaVersion;

  /// The backup this one replaced, kept by the server so that backing up a
  /// damaged or emptied phone does not destroy the last good copy (owner's
  /// decision, 2026-12-21). Null when there is none yet, or when the server
  /// has not been given the columns for it (`docs/cloud_backup_setup.sql`).
  final CloudBackupInfo? previous;
}

/// Reads and writes one account's backup, and keeps the one before it.

abstract interface class CloudBackupService {
  /// Whether this build can talk to a backup backend at all.
  bool get isAvailable;

  /// Metadata for the current account's backup, or null if there is none.
  /// Does not download the payload.
  Future<CloudBackupInfo?> head();

  /// Uploads [payload] to [forUserId]'s slot. What was stored becomes the
  /// previous backup (the server does that, in the same write).
  ///
  /// [forUserId] is the account the caller checked before it started
  /// building the payload. If the live session belongs to anyone else by
  /// the time the request is made, this throws
  /// [CloudBackupFailureKind.accountChanged] and sends nothing: the payload
  /// is the device's data, approved for that account only.
  Future<CloudBackupInfo> upload({
    required String forUserId,
    required String payload,
    required String appVersion,
    required int dbSchemaVersion,
  });

  /// Downloads [forUserId]'s stored export envelope, or with [previous] the
  /// one before it; throws [CloudBackupFailureKind.accountChanged] if the
  /// live session is no longer that account, and
  /// [CloudBackupFailureKind.noBackupYet] if there is no such backup.
  Future<String> download({required String forUserId, bool previous = false});
}

/// Throws [CloudBackupFailureKind.accountChanged] unless the live session
/// ([currentUserId]) is still [expectedUserId], and
/// [CloudBackupFailureKind.notSignedIn] if there is none.
///
/// Shared by every implementation so the rule is tested once, without the
/// network.
void ensureSameAccount({
  required String? currentUserId,
  required String expectedUserId,
}) {
  if (currentUserId == null) {
    throw const CloudBackupFailure(CloudBackupFailureKind.notSignedIn);
  }
  if (currentUserId != expectedUserId) {
    throw const CloudBackupFailure(CloudBackupFailureKind.accountChanged);
  }
}

/// Used when the build carries no credentials. ADR-6: a capability that
/// isn't there degrades, it never throws at the call site that asks whether
/// it exists.
class DisabledCloudBackupService implements CloudBackupService {
  const DisabledCloudBackupService();

  @override
  bool get isAvailable => false;

  @override
  Future<CloudBackupInfo?> head() async => null;

  @override
  Future<CloudBackupInfo> upload({
    required String forUserId,
    required String payload,
    required String appVersion,
    required int dbSchemaVersion,
  }) async =>
      throw const CloudBackupFailure(CloudBackupFailureKind.notConfigured);

  @override
  Future<String> download({
    required String forUserId,
    bool previous = false,
  }) async =>
      throw const CloudBackupFailure(CloudBackupFailureKind.notConfigured);
}
