import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khushu/core/database/khushu_database.dart';

/// Whether this phone has seen the intro and the first-use tour.
typedef OnboardingState = ({bool introSeen, bool tourSeen});

/// Remembers, on this device, what the person has already been shown, so
/// neither the intro nor the tour comes back unasked.
abstract interface class OnboardingRepository {
  Future<OnboardingState> load();

  Future<void> markIntroSeen();

  /// [seen] false brings the tour back once (Settings → Show the tour
  /// again).
  Future<void> setTourSeen(bool seen);
}

/// Stores the flags in the encrypted local database's preferences table.
final class DriftOnboardingRepository implements OnboardingRepository {
  DriftOnboardingRepository(this._db);

  static const _intro = 'onboarding.intro_seen';
  static const _tour = 'onboarding.tour_seen';

  final KhushuDatabase _db;

  Future<bool> _flag(String key) async {
    final row = await (_db.select(
      _db.appPreferences,
    )..where((p) => p.key.equals(key))).getSingleOrNull();
    return row?.value == 'yes';
  }

  Future<void> _set(String key, bool value) => _db
      .into(_db.appPreferences)
      .insertOnConflictUpdate(
        AppPreferencesCompanion.insert(key: key, value: value ? 'yes' : 'no'),
      );

  @override
  Future<OnboardingState> load() async =>
      (introSeen: await _flag(_intro), tourSeen: await _flag(_tour));

  @override
  Future<void> markIntroSeen() => _set(_intro, true);

  @override
  Future<void> setTourSeen(bool seen) => _set(_tour, seen);
}

final onboardingRepositoryProvider = Provider<OnboardingRepository>(
  (ref) => throw StateError('onboardingRepositoryProvider must be overridden.'),
);

/// The saved flags. Invalidated after each change.
final onboardingProvider = FutureProvider<OnboardingState>(
  (ref) => ref.watch(onboardingRepositoryProvider).load(),
);
