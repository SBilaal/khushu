import 'package:meta/meta.dart';

/// What the phone reported when it tried a Strict lock.
enum StrictLockOutcome {
  /// The lock was called and the phone was seen locked afterwards.
  locked,

  /// The phone was already locked when the lock was due, so the lock
  /// itself proves nothing.
  alreadyLocked,

  /// The lock was called, but the phone could not confirm it locked.
  unconfirmed,

  /// The lock was not made, for the reason given.
  failed,
}

/// One attempt at a Strict lock, as reported by the phone.
@immutable
final class StrictLockAttempt {
  StrictLockAttempt({
    required this.attemptedAt,
    required this.outcome,
    this.reason,
  }) {
    if (!attemptedAt.isUtc) {
      throw ArgumentError.value(attemptedAt, 'attemptedAt', 'must be UTC');
    }
  }

  final DateTime attemptedAt;
  final StrictLockOutcome outcome;

  /// Why it failed, in the phone's words; null otherwise.
  final String? reason;

  @override
  bool operator ==(Object other) =>
      other is StrictLockAttempt &&
      other.attemptedAt == attemptedAt &&
      other.outcome == outcome &&
      other.reason == reason;

  @override
  int get hashCode => Object.hash(attemptedAt, outcome, reason);
}

/// A Strict lock the app asked the phone for, and what is known about it.
/// With no [attempt], the lock was only requested: if [at] has passed, the
/// phone recorded nothing (it may have been off or held the alarm), which
/// is never treated as a failure or a success.
@immutable
final class StrictLockRecord {
  StrictLockRecord({
    required this.id,
    required this.occurrenceId,
    required this.at,
    this.attempt,
  }) {
    if (!at.isUtc) throw ArgumentError.value(at, 'at', 'must be UTC');
  }

  /// The arrival delivery's id, so it is deterministic per occurrence and
  /// plan revision.
  final int id;
  final String occurrenceId;

  /// When the lock was asked for, UTC.
  final DateTime at;
  final StrictLockAttempt? attempt;

  @override
  bool operator ==(Object other) =>
      other is StrictLockRecord &&
      other.id == id &&
      other.occurrenceId == occurrenceId &&
      other.at == at &&
      other.attempt == attempt;

  @override
  int get hashCode => Object.hash(id, occurrenceId, at, attempt);
}
