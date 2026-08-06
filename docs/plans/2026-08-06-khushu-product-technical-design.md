# Khushu' product and technical design

**Status:** validated product design; implementation has not started  
**Date:** 2026-08-06  
**Audience:** project creator, future implementer, and portfolio/interview reviewers

## 1. Product summary

Khushu' is a Flutter-first, local-first ritual-support app that helps a person reach a chosen moment of action around salah. It is not a prayer-content library, a social network, an app blocker, or a tool that claims to verify worship.

The core promise is modest and testable: calculate a transparent offline prayer schedule, let the user define personal action times, and provide reliable, respectful reminders with an optional Android-only strict lock. The user always retains ordinary device access after the strict lock by entering their existing device credential.

The project is intentionally designed to make mobile constraints visible. Its public story is not “we forced someone to pray”; it is “we designed the strongest permitted intervention while respecting consent, platform rules, and personal privacy.”

## 2. Goals, non-goals, and success criteria

### Goals

- Provide an offline, reproducible prayer schedule from an explicitly configured calculation profile.
- Keep calculated prayer starts distinct from mosque/congregation times and a user's own preparation target.
- Make reminder reliability and graceful platform fallbacks first-class product behaviour.
- Support local history and a non-punitive habit view without making religious validity claims.
- Demonstrate Flutter/Dart, Riverpod, native platform integration, secure local persistence, Firebase sync, testing, and CI/CD in a small, polished project.

### Non-goals

- Blocking other apps, preventing device unlock, or trapping a user in Khushu'.
- Requiring an account, network connection, background location, or sensor tracking for core use.
- Declaring a prayer accepted, valid, or actually performed.
- Payments, social features, a broad content library, or an AI feature in the MVP.
- Automatically identifying mosque attendance or prayer from raw location/sensor data.

### Success criteria

1. A user can configure a trustworthy offline schedule and action plan in under two minutes.
2. A user can understand why every sensitive permission is requested and repair a broken capability from the app.
3. Every scheduled reminder is traceable to a saved profile, rule, and occurrence snapshot.
4. Core scheduling, timing classification, and state transitions are deterministic and thoroughly tested.
5. A reviewer can understand the architecture, capability matrix, privacy boundary, and trade-offs from the README and a short demo.

## 3. Product principles

1. **Voluntary, not coercive.** Khushu' can add friction through a user-armed Android system lock, but it cannot block a user's ordinary device access after unlock.
2. **Local calculation is authoritative.** A network prayer-times API may compare or refresh data, but it never silently determines a lock or replaces local calculation.
3. **Facts over claims.** The app records actions and timestamps. It uses factual labels such as “recorded within calculated window,” not religious judgments.
4. **Fail closed for strictness.** If Android cannot guarantee the prerequisites for Strict Arrival, the feature is disarmed rather than silently weakened.
5. **Minimum data and permission scope.** No account or location permission is required to begin; background location and raw sensor collection are excluded from the MVP.

## 4. Core domain language

| Term | Meaning |
| --- | --- |
| `PrayerTimesProfile` | Calculation inputs: location anchor, IANA time zone, method, madhhab, high-latitude rule, offsets, rounding, and engine version. |
| `PrayerActionPlan` | The user's selected prayers, one global intervention tier, arming period, and completion-confirmation delay. It plans an action; it does not represent prayer itself. |
| `PrayerCustomRule` | Per-prayer personal action time: either an offset from the calculated start or a fixed local clock time. |
| Prayer occurrence | A calculated daily prayer start plus a snapshot of the profile and custom rule used when the app schedules work. |
| Check-in event | An immutable, voluntary user action such as `preparing` or `prayed`. |
| Timing classification | A derived factual label for a `prayed` check-in: before, within, or after the app's calculated tracking window. |
| Scheduled delivery | Local bookkeeping for an alarm/notification/lock action and its capability state. |

### Prayer-time model

Prayer times are deterministic only for the complete input vector: coordinates, local Gregorian date, IANA time-zone/DST interpretation, calculation method, madhhab, high-latitude rule, offsets/rounding, and engine version. They are not fixed merely by city or madhhab.

In the usual model, method settings chiefly determine Fajr/Isha angles or intervals, while madhhab changes Asr's shadow factor. A daily schedule therefore changes with season, travel, DST, profile changes, and per-prayer adjustments.

### Calculation reproducibility contract

The implementation pins a reviewed `adhan_dart` version and serializes both a named method identifier and its resolved numerical parameters (angles, intervals, offsets, high-latitude setting, madhhab, and rounding rule). The initial visible default is Muslim World League (MWL); it is not presented as universally correct and can be changed during onboarding or later in settings. Calculation is performed at engine precision, then normalized to the profile's documented minute-rounding rule before an occurrence, action target, or delivery is created. A profile snapshot always includes the resolved parameter values and engine version, so a library upgrade cannot silently rewrite history.

Khushu' maintains three separate concepts:

1. **Calculated prayer start** — the astronomical reference.
2. **Personal action time** — an explicit `PrayerCustomRule`, possibly matching a mosque/congregation routine.
3. **Completion check-in time** — when the user tapped `I prayed`.

The app does not treat a mosque time or personal action time as a replacement for the calculated prayer start.

A `PrayerCustomRule` may model a user's mosque routine, but it is always user-entered convenience data in the MVP. Khushu' does not claim it is a verified mosque timetable and does not import mosque schedules in v1.

## 5. MVP experience

### Onboarding and location

The user can set their prayer location through one of three explicit paths:

1. use current device location;
2. search for a place; or
3. pin a location on a map.

The chosen location is saved as the local `PrayerTimesProfile` location anchor. A foreground travel check may later suggest a profile update when the user opens the app in a materially different place or time zone; it never changes the schedule silently. There is no continuous/background tracking.

The user reviews their calculation method and madhhab, then selects prayers and creates one global `PrayerActionPlan`. The plan supports next-prayer, today, and recurring arming periods. Each selected prayer can have a `PrayerCustomRule` based on a relative offset or a fixed local clock time. The plan has one global intervention tier and one global completion-confirmation delay.

### Arrival and check-in flow

At the first arrival for an occurrence, Khushu' offers:

- `Begin preparation`
- `I prayed`
- `Remind me in 5 minutes`

The five-minute reminder is available only once. Its follow-up exposes only `Begin preparation` and `I prayed`.

`Begin preparation` does not open a guided prayer screen. It records a voluntary `preparing` event, clears the active alert, and schedules one completion-confirmation notification after the configured global delay. This keeps the user off the app rather than adding ritual content they do not need.

`I prayed` records a terminal voluntary check-in and cancels any outstanding deliveries for that occurrence. The completion prompt exposes `I prayed`; no response is recorded as `unresolved`, never as a moral failure. Users can always use system Home/Back controls; the app does not attempt to trap them.

### Habit view and timing classification

The habit view shows actions and patterns without gamified streak penalties. It can group history by prayer and week/month, for example:

- recorded within calculated window;
- recorded after calculated window;
- preparation started by the personal action plan; and
- unresolved occurrences.

`Prayer status` (`preparing`, `prayed`, `unresolved`) and `Prayer timing` (`beforeWindow`, `withinWindow`, `afterWindow`) are separate. Timing is derived only for a `prayed` event from the exact occurrence snapshot that existed that day. This avoids reclassifying yesterday's history after a user changes location, method, or madhhab.

The boundaries are factual app calculations, not religious rulings. The dashboard must never say “accepted,” “valid,” or assert that the app verified prayer. For v1, Isha's tracking boundary is the next calculated Fajr and is documented as an app analytics convention, not a universal legal conclusion.

### Timing boundary contract

For a snapshot on its source local date, a tracking window starts inclusively and ends exclusively:

| Prayer | Tracked window |
| --- | --- |
| Fajr | `[fajr, sunrise)` |
| Dhuhr | `[dhuhr, asr)` |
| Asr | `[asr, maghrib)` |
| Maghrib | `[maghrib, isha)` |
| Isha | `[isha, next calculated fajr)` |

All snapshots retain UTC instants and the source IANA zone. A notification action has an unambiguous occurrence ID. A later, manual `I prayed` check-in asks the user to choose an unresolved occurrence; it is never guessed from the current profile. A timestamp before the start is `beforeWindow`, one in `[start, end)` is `withinWindow`, and one at/after the end is `afterWindow`.

## 6. Intervention tiers and platform capability matrix

| Capability | Android | iOS |
| --- | --- | --- |
| Offline calculation, local history, optional sync | Full | Full |
| Standard reminder and check-in actions | Full | Full |
| Focused Arrival | Permission-aware full-screen/heads-up fallback | Notification only; no takeover promise |
| Strict Arrival | User-enabled Device Admin lock plus exact-alarm prerequisite | Not supported |
| Motion Session suggestion (later) | Possible only as explicit, bounded, visible operation | No parity promised |
| Mosque Arrival Signal (later) | Foreground location only | Foreground location only |

### Gentle

Gentle uses normal scheduled notifications and the arrival actions above.

### Focused

Focused requests Android's strongest allowed presentation. Full-screen intents are intrusive and may require user permission; on an unlocked device, or when full-screen access is unavailable, the correct fallback is a high-priority heads-up/expanded notification. iOS remains a notification-based experience.

### Strict Arrival (Android only)

Strict Arrival calls Android's Device Admin lock only after the user explicitly enables Device Admin and arms the plan. It does not know the device credential, disable the user's normal apps, or prevent ordinary device use after the user unlocks with their own credential.

Strict Arrival is **not** a consumer-app kiosk mode, Accessibility-based app blocker, photo-gated dismissal, or forced full-screen flow. True lock-task/kiosk behaviour is for dedicated/enterprise-managed devices and is out of scope.

Strict can arm only when exact-alarm access is currently available. If exact-alarm access or Device Admin is denied/revoked, Khushu' immediately disarms Strict Arrival and provides a repair explanation. It never silently downgrades a strict plan to an approximate alarm or ordinary notification.

Notification permission is also required to arm Strict Arrival: the user needs a visible arrival/check-in path as well as the lock. If permission is revoked, Strict disarms. The lock is an attempted system action at a precisely scheduled instant, not a guarantee that survives a powered-off device, OEM battery restrictions, incompatible enterprise policy, or other system failure. `ScheduledDelivery` records requested, attempted, completed, and failed states where the platform can report them; the UI never claims a lock was delivered when it cannot establish that fact.

## 7. Architecture

### Structure

Khushu' uses feature-oriented clean architecture:

```text
Flutter views
  -> Riverpod presentation controllers and dependency wiring
  -> plain-Dart use cases/domain services
  -> repository interfaces
  -> local database, Firebase, calculation engine, and platform adapters
```

Riverpod is the presentation-layer choice, not the place for business rules. It provides reactive UI state and test-time dependency overrides for fakes such as a clock, scheduler, local database, or platform capability service. Calculation, classification, scheduling decisions, and sync rules remain plain Dart so they can be unit tested without Flutter.

### Main services and adapters

- **Prayer calculation service:** calculates the daily schedule from `PrayerTimesProfile`; an offline Dart implementation is authoritative.
- **Occurrence planner:** applies `PrayerCustomRule` and produces snapshot-backed occurrences/deliveries.
- **Delivery scheduler:** creates/cancels OS notification and alarm work behind an interface.
- **Android strict adapter:** queries Device Admin/exact-alarm capability and invokes the system lock only when allowed.
- **Capability service:** exposes live notification, exact-alarm, full-screen, location, and Device Admin state.
- **History repository:** persists events and computes tracker projections.
- **Sync coordinator:** owns the durable outbox and cloud reconciliation.

### Local-first and optional sync

The encrypted local database is the source of truth. The app works before login and while offline.

When the user explicitly enables backup, Firebase Authentication creates/links an identity. Google sign-in is available on Android and iOS; iOS also offers Sign in with Apple. This allows a person to use the same Google-backed account across platforms while satisfying the iOS equivalent-login requirement. Linked providers resolve to one Firebase user ID.

Cloud sync receives only non-location preferences, `PrayerActionPlan`/`PrayerCustomRule` values, and immutable voluntary check-in events. Exact coordinates, raw location samples, and future raw motion samples remain local. A new device asks the user to choose its prayer location.

There is exactly one logical active `PrayerActionPlan` per backed-up user in v1. Its requested tier syncs, but each device computes an `EffectiveDevicePlan` from local capabilities. An iOS device retains the synced preference and states that Strict is unavailable there; it delivers the normal reminder subset without changing the remote requested tier. An eligible Android device may arm Strict only after its own permission checks succeed.

## 8. Data model and sync strategy

### Stored domain data

| Record | Storage | Reason |
| --- | --- | --- |
| `PrayerTimesProfile` | Local | Retains calculation inputs, local location anchor, and engine version. |
| `PrayerActionPlan` | Local and syncable preferences | Holds selected prayers, tier, arming period, and delay. |
| `PrayerCustomRule` | Local and syncable preferences | Preserves personal timing independently of calculated starts. |
| Occurrence snapshot | Local | Explains past delivery/check-in decisions after settings change. |
| `CheckInEvent` | Local and syncable | Immutable facts: UUID, occurrence ID, event type, timestamp, device ID. |
| `ScheduledDelivery` | Local | Cancels/rebuilds OS work and records capability/error state. |
| `SyncOutbox` | Local | Durable, idempotent pending mutation queue. |

### Sync rules

- Check-in events merge by UUID (set union). Replays and multiple callbacks cannot create duplicate history.
- Occurrence IDs are random opaque UUIDs, never hashes of coordinates, time, or calculation inputs. A synced check-in carries its prayer key, source local date/time zone, recorded timestamps, and source-derived timing/adherence labels, but no coordinates or full occurrence snapshot. A receiving device displays it as history recorded under the source device's profile; it does not recalculate or reclassify it using its own location.
- The daily occurrence schedule is derived and does not sync as a future calendar.
- Settings carry revision, updated timestamp, and device ID. Concurrent updates use last-write-wins and surface an “updated on another device” notice rather than attempting an unsafe field merge of strict settings.
- Local writes commit before an outbox item is added. Network failure cannot delay a reminder action or history record.
- The coordinator retries outbox work with bounded exponential backoff when connectivity returns.

## 9. Reliability and error handling

Capabilities are live state, not onboarding facts. The planner rebuilds deliveries after profile, plan, or rule changes; app startup; reboot; date/time-zone/time changes; and Android exact-alarm permission changes.

Every delivery ID is deterministically derived from occurrence, action plan, and trigger type. Rebuilding replaces stale work instead of adding duplicates. Notification actions include an idempotency key, so a duplicate tap, process death, or delayed platform callback cannot create duplicate `prayed` records.

| Failure or change | Required behaviour |
| --- | --- |
| Exact-alarm access absent/revoked | Strict is disarmed with a repair action; no approximate strict fallback. |
| Device Admin disabled | Strict is disarmed immediately. |
| Notification permission denied | The dashboard states reminders are inactive and explains how to repair them. |
| Full-screen access unavailable | Focused falls back to a high-priority normal notification. |
| Location lookup fails | Keep last confirmed profile; never silently replace it. |
| Reboot/time-zone/date change | Recalculate future occurrences and rebuild deterministic deliveries. |
| Duplicate notification action | Persist one event through the action idempotency key. |
| Sync/network failure | Local result remains final locally; outbox retries later. |
| Clock moved backward/forward | Rebuild from the current profile/time context; delivery IDs prevent duplicate logical events. |

## 10. Privacy, security, and data lifecycle

- No account is required. Sign-in is only for opt-in backup.
- Prayer location is requested just in time through the user-selected map/search/current-location path. No background location is requested in the MVP.
- Local records are encrypted at rest. The database encryption key and auth/session credentials are held with Android Keystore/iOS Keychain-backed secure storage.
- Firebase security rules must restrict all documents to the authenticated user ID. No raw location or motion data is sent to Firebase.
- Notifications support detailed or discreet lock-screen wording. Discreet wording reveals neither prayer name nor check-in status.
- No advertising SDKs, behavioural analytics, sale/share of location, or worship profiling. Crash diagnostics, if enabled, must be scrubbed of profile/history content and separately disclosed.
- Deleting a local profile removes the related database records and encryption key. A cloud-backup user can delete remote data and the account in-app only while online: a transactional deletion request is durably queued, acknowledged by the remote deletion workflow, then followed by local credential/key removal. The workflow deletes cloud documents before deleting the Auth account and records completion. If a signed-out/deleted account later returns online from an old device, sync is rejected and the user is offered a clear choice to retain local-only data or erase it. Local writes and their corresponding outbox mutations are committed in one database transaction.

### Deferred, explicitly opt-in experiments

**Motion Session suggestion:** After `Begin preparation`, an Android experiment may process a bounded accelerometer/gyroscope window on-device and offer a completion *suggestion*. It must never write a `prayed` event automatically, and raw samples are discarded by default. Phone motion is not worship verification; if the phone is put down, it may have no meaningful signal.

**Mosque Arrival Signal:** A user may later save a mosque location, then explicitly request a foreground proximity check. It can say “near your saved mosque,” never “you attended” or “you prayed.” Background geofencing/location is excluded because it is unnecessary for the MVP and significantly increases privacy and store-review obligations.

## 11. Verification and release readiness

### Test plan

| Layer | Evidence |
| --- | --- |
| Pure Dart unit tests | Calculation methods, madhhab/Asr, offsets, DST, time zones, high latitudes, `PrayerCustomRule` resolution, and timing classification. |
| Domain state tests | Arrival action transitions, one-time five-minute reminder, completion prompt cancellation, strict prerequisites, and idempotency. |
| Repository tests | Encryption/migrations, event UUID union, outbox retry, settings conflict notice, local/cloud deletion. |
| Widget tests | Onboarding, capability-repair copy, tracker labels, privacy modes, and all arrival actions. |
| Firebase emulator tests | Auth/provider linking and Firestore user-isolation rules. |
| Android integration/manual release checks | Reboot reschedule, revoked exact alarms, notification actions, Device Admin disarm/lock, lock-screen privacy. |
| iOS smoke checklist | Standard reminders, auth, sync, privacy wording, and explicit absence of Strict Arrival. |

### CI/CD

Every pull request runs format checks, static analysis, unit/widget tests, coverage, and an Android debug build. Release CI produces a signed Android artifact, a versioned changelog, and release-check evidence. Secrets stay in CI/Firebase configuration, never in source control.

## 12. Portfolio and README plan

The README should open with a one-minute reviewer path:

1. Product purpose and explicit non-goals.
2. Architecture/data-flow diagram.
3. Android/iOS capability and fallback matrix.
4. Decision records: local calculation, timing terminology, exact-alarm fail-closed behaviour, Device Admin boundary, and local-first sync.
5. Privacy model, tests, CI badge, setup instructions, and demo video.

A short demo should show:

1. Choosing a location and visible calculation profile.
2. Creating a `PrayerActionPlan` and custom rules.
3. A simulated arrival/check-in flow and tracker classification.
4. Exact-alarm/Device Admin repair state for Strict Arrival.
5. Opt-in backup and an offline-sync reconciliation example.

The demo must show that iOS has the reminder subset and that Android strictness is explicitly platform-specific. This is evidence of release readiness, not a claim of false platform parity.

## 13. MVP versus later

### Strict MVP

- Offline daily calculations and profile configuration.
- Map/search/current-location profile selection with foreground travel suggestion.
- `PrayerActionPlan`, selected prayers, global tiers/arming, relative and fixed `PrayerCustomRule`s.
- Gentle reminders and check-in/completion prompt state machine.
- Habit tracker with profile-snapshot timing classification.
- Local encrypted history; opt-in Firebase backup with Google/Apple identity support.
- Android Focused fallback and Strict Arrival with real capability gating.
- Test suite, CI, README, capability documentation, and demo.

### Later only

- Motion Session completion-suggestion beta.
- Mosque Arrival Signal foreground proximity check.
- Mosque timetable integration/import.
- Per-prayer completion delays, richer calendar rules, and broader tracker analytics.
- Any background location/geofence capability.
- Social, payments, content library, or AI features.

## 14. Key external references

- [PrayTimes calculation manual](https://praytimes.org/docs/manual-v2)
- [Adhan Dart reference implementation](https://github.com/prayer-timetable/adhan_dart)
- [AlAdhan prayer-times API](https://aladhan.com/prayer-times-api)
- [Android alarm guidance](https://developer.android.com/develop/background-work/services/alarms)
- [Android notification/full-screen guidance](https://developer.android.com/develop/ui/compose/notifications/create-notification)
- [Android DevicePolicyManager](https://developer.android.com/reference/android/app/admin/DevicePolicyManager)
- [Google Play background-location requirements](https://support.google.com/googleplay/android-developer/answer/9799150)
- [Firebase account linking](https://firebase.google.com/docs/auth/flutter/account-linking)

## 15. Interview narrative

The strongest concise explanation of Khushu' is:

> “I treated prayer support as a reliability and consent problem, not an app-blocking problem. The core schedule is deterministic and offline. Personal action rules remain separate from calculated prayer times. Android Strict Arrival is a fully informed, fail-closed Device Admin experiment; iOS gets an honest reminder fallback. History records user actions and profile-snapshot timing, never a religious validity claim. I made the trade-offs executable through pure-Dart tests, platform capability gates, an encrypted local source of truth, and an opt-in sync queue.”
