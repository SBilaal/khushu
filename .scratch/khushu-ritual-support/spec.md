# Khushu' ritual-support MVP

Status: ready-for-agent

## Problem Statement

People who want to establish and keep salah need a reliable, respectful way to act at prayer-related times. Existing reminder apps often blur three different concepts: the calculated start of salah, a mosque/congregation routine, and the time a person wants to begin preparation. Aggressive app blockers create an equally poor fit: they overstate what mobile platforms can control, compromise user autonomy, and are difficult to justify on privacy and store-policy grounds.

Khushu' needs to provide a trustworthy offline schedule, let users choose personal action times, and record voluntary check-ins without claiming that worship was verified or legally valid. It must be useful before an account or network connection exists, while still demonstrating production-grade Flutter architecture, platform capability handling, local persistence, optional Firebase backup, and release readiness.

## Solution

Build Khushu' as a Flutter-first, local-first ritual-support application. A user configures a `PrayerTimesProfile` from an explicit location and calculation settings, then creates one `PrayerActionPlan` for selected prayers. Each prayer can use a `PrayerCustomRule` based on the calculated start plus an offset or an explicit local clock time.

At the action time, the app presents a minimal arrival flow: `Begin preparation`, `I prayed`, and a one-time five-minute reminder. Beginning preparation records a voluntary event without opening an unnecessary prayer screen; a later completion prompt asks for an optional `I prayed` check-in. The history view derives factual timing classifications from the original occurrence snapshot instead of making religious validity claims.

Android adds permission-aware Focused Arrival and a deliberately constrained Strict Arrival experiment. Strict locks the device only after the user enables Device Admin and the app has exact-alarm and notification access. It does not block apps or prevent ordinary use after the user unlocks with their normal credential. iOS receives the reliable reminder/history/sync subset with no false parity claim.

## User Stories

1. As a person who wants to support my salah routine, I want to use Khushu' without creating an account, so that I can begin privately and offline.
2. As a global user, I want to set my prayer location from current location, search, or a map pin, so that the schedule reflects where I am.
3. As a privacy-conscious user, I want current location requested only after I choose it, so that Khushu' does not track me by default.
4. As a traveller, I want Khushu' to suggest a location update only when I open the app in a materially different place or time zone, so that the schedule does not silently change.
5. As a user, I want to review and change the calculation method, madhhab, high-latitude treatment, offsets, and rounding, so that the schedule is transparent and adaptable.
6. As a user, I want the app to calculate prayer starts on-device, so that reminders continue when the network is unavailable.
7. As a user, I want calculated salah starts kept separate from mosque and personal routines, so that a convenience time never overwrites the reference schedule.
8. As a user with a mosque routine, I want to enter a fixed local action time for each prayer, so that reminders can fit my chosen routine without claiming it is an official mosque timetable.
9. As a user with a flexible routine, I want to set an action time relative to the calculated prayer start, so that it follows seasons, travel, and DST changes.
10. As a user, I want to choose which prayers participate in one global `PrayerActionPlan`, so that the app only intervenes when I intend it to.
11. As a user, I want to arm that plan for the next prayer, today, or recurring use, so that I can choose the appropriate level of commitment.
12. As a user, I want to choose Gentle, Focused, or Strict intervention, so that I can opt into the amount of friction I need.
13. As a user receiving the first arrival reminder, I want to choose `Begin preparation`, `I prayed`, or one five-minute reminder, so that the flow is brief and intentional.
14. As a user receiving the one-time follow-up, I want it to offer only `Begin preparation` and `I prayed`, so that repeated snoozing does not become the default interaction.
15. As a user who begins preparation, I want the app to leave me out of the app while scheduling one later completion prompt, so that it supports action rather than screen time.
16. As a user, I want `I prayed` to cancel pending reminders for that occurrence, so that I am not interrupted after a voluntary completion check-in.
17. As a user who does not respond, I want an occurrence to remain unresolved without shame language or escalation, so that recovery remains possible.
18. As a user, I want to see whether I recorded a check-in before, within, or after the app's calculated tracking window, so that I can understand patterns without receiving a religious ruling.
19. As a user, I want to see preparation and completion timing against my own `PrayerCustomRule`, so that I can identify which routines are hardest to begin promptly.
20. As a user, I want past timing classification to retain the profile that generated it, so that later travel or settings changes do not rewrite history.
21. As an Android user, I want a Focused reminder to degrade visibly to a normal high-priority reminder when full-screen access is unavailable, so that the app stays honest about platform limits.
22. As an Android user who explicitly wants Strict Arrival, I want the app to require exact-alarm, notification, and Device Admin access before arming it, so that a strict plan is not a misleading promise.
23. As an Android user, I want Strict Arrival to lock the device but allow normal use after I unlock with my existing credential, so that it is a voluntary nudge rather than an app blocker.
24. As an Android user, I want Strict Arrival to disarm and explain how to repair it when a prerequisite is revoked, so that I can make an informed choice.
25. As an iOS user, I want dependable reminder, history, and backup behaviour without Android-only lock promises, so that the app is clear about its capabilities.
26. As a user, I want a private lock-screen notification mode, so that reminder details and check-in status are not exposed to bystanders.
27. As a user, I want all essential history and preferences stored locally and encrypted, so that the app works offline and protects sensitive routine data.
28. As a user who opts into backup, I want to sign in with Google on either platform or Apple on iOS, so that my data can follow me across devices.
29. As a backup user, I want synced check-ins to retain their source timing classification without uploading my precise location, so that cross-device history remains meaningful and private.
30. As a backup user, I want a visible notice when another device changed shared settings, so that strict behaviour is never silently changed by sync.
31. As a user, I want notifications and check-ins to remain correct after reboot, time-zone changes, permission changes, or transient network failures, so that the routine survives normal mobile failures.
32. As a user, I want duplicate notification taps or delayed callbacks to create only one check-in, so that my history is accurate.
33. As a user, I want to delete local data or my cloud backup/account from within the app, so that I retain control over my information.
34. As a future beta participant, I want any motion-based suggestion to run only after opt-in and never automatically mark a prayer complete, so that a weak phone-motion signal is not treated as verification.
35. As a future beta participant, I want a foreground mosque-proximity check to say only that I am near my saved mosque, so that the app does not infer attendance or worship.
36. As a reviewer, I want a concise explanation of calculation inputs, Android/iOS constraints, privacy boundaries, tests, and fallbacks, so that I can assess the engineering decisions quickly.

## Implementation Decisions

- Use feature-oriented clean architecture. Flutter views use Riverpod for presentation state and dependency wiring; domain rules remain plain Dart and do not depend on Flutter or Riverpod.
- Treat the encrypted local database as the source of truth. Firebase is an explicit backup/sync adapter, not the live source for reminder decisions.
- Use `PrayerTimesProfile` for the complete calculation input vector: local location anchor, IANA time zone, named calculation method plus resolved numerical parameters, madhhab, high-latitude rule, offsets, rounding, and calculation-engine version.
- Pin a reviewed offline prayer-calculation engine version. Persist resolved numeric parameters and rounding so a library update cannot alter past history. The initial visible method default is Muslim World League and must remain user-changeable.
- Model one logical active `PrayerActionPlan` per backed-up user in v1. It stores selected prayers, global tier, arming period, and global completion delay. Each selected prayer has one `PrayerCustomRule` with either a relative offset or fixed local time.
- Make daily prayer occurrences derived values. Persist an occurrence snapshot only when work is scheduled or a check-in is recorded, including the source calculation/profile version and relevant UTC instants.
- Define timing windows as inclusive start/exclusive end: Fajr to sunrise; Dhuhr to Asr; Asr to Maghrib; Maghrib to Isha; Isha to the next calculated Fajr. Present these as the app's tracking convention, not religious acceptance or validity.
- Persist immutable voluntary check-in events with random opaque UUIDs, occurrence ID, prayer key, source local date/time zone, event type, timestamps, and source-derived labels. Never derive IDs from coordinates, times, or calculation inputs.
- Separate status from timing. Status is `preparing`, `prayed`, or unresolved; timing classification is `beforeWindow`, `withinWindow`, or `afterWindow` and is derived only for a `prayed` event.
- Implement the arrival flow as a state machine: first arrival offers preparation, completion, and one five-minute reminder; that follow-up removes the reminder action; preparation schedules one completion prompt; completion cancels all remaining deliveries; no response remains unresolved.
- Generate deterministic delivery identifiers from an occurrence, plan, and trigger type. Attach idempotency keys to actions so duplicate callbacks cannot produce duplicate events.
- Rebuild deliveries after profile/plan/rule edits, app startup, reboot, date/time-zone/time changes, and relevant Android permission changes.
- Represent notification, exact-alarm, full-screen, location, and Device Admin state through a capability adapter. Capabilities are read live when planning work, not assumed from onboarding.
- Treat Android Strict Arrival as fail-closed. Require notification permission, exact-alarm access, and Device Admin before arming. If any prerequisite disappears, disarm and expose a repair path. Do not silently replace it with an inexact alarm or normal reminder.
- Record strict-delivery requested, attempted, completed, and failed states when Android exposes them. Do not claim a lock was delivered when the device was powered off, restricted by OEM policy, or otherwise unobservable.
- Do not use Accessibility Services, lock-task/kiosk mode, forced home navigation, password capture, app blocking, or photo-gated dismissal.
- Keep iOS on the reminder/history/auth/sync subset. If a synced plan requests Strict, iOS exposes it as unavailable and uses its normal reminder subset without overwriting the synced preference. Eligible Android devices separately derive an `EffectiveDevicePlan` from their local capability state.
- Store location anchors, occurrence snapshots, scheduled deliveries, raw location, and any future raw motion data locally only. A new device must choose its own location anchor.
- Sync non-location preferences and immutable check-ins through a durable outbox. Commit the local write and outbox mutation atomically. Merge check-ins by UUID; apply versioned last-write-wins to settings and display a cross-device update notice.
- Sync check-ins with source timing/adherence labels and no full occurrence snapshot or coordinates. A receiving device displays source-device history and never reclassifies it using its own profile.
- Support Google authentication on Android and iOS and Sign in with Apple on iOS. Link providers to one Firebase identity where applicable.
- Use secure platform storage for database encryption keys and authentication/session credentials. Enforce per-user Firebase security rules.
- Provide detailed and discreet notification copy. Do not add advertising SDKs, behavioural analytics, or background location in the MVP.
- Support local profile deletion. Require connectivity for cloud-account deletion, complete remote data deletion before account deletion, then remove local credentials/keys after acknowledgement. If an old device returns after account deletion, reject sync and offer retain-local-only or erase-local options.

## Testing Decisions

### Primary seam

The primary behavioural seam is a plain-Dart `PrayerActionPlanCoordinator` application service. Given a `PrayerTimesProfile`, `PrayerActionPlan`, `PrayerCustomRule`s, a clock, current capability state, persisted history, and platform delivery adapter, it produces occurrence snapshots, scheduled deliveries, check-in outcomes, tracker projections, and repair states. This is the highest useful seam because it tests product behaviour without Flutter widgets, a real notification system, Firebase, or a real device.

Use fakes for clock, calculator, repository, capability adapter, delivery scheduler, and sync transport at this seam. Assert observable outcomes: which deliveries are requested/cancelled, which immutable events exist, which repair state is exposed, and which tracker classification is derived. Do not assert private implementation steps, provider internals, database query count, or exact class collaboration.

### Test coverage

- Unit-test the calculation adapter and occurrence planner with representative coordinates, methods, madhhab/Asr, offsets, rounding, DST, time-zone changes, high-latitude handling, and engine-version snapshots.
- Unit-test the coordinator's arrival-state transitions, one-time five-minute reminder, completion-prompt cancellation, unresolved outcome, exact timing-window boundaries, action idempotency, strict fail-closed gating, and reboot/time-change rebuilding.
- Repository tests must cover encrypted-local persistence, migrations, atomic outbox writes, UUID event union, versioned setting conflict notices, cloud deletion, and old-device post-deletion behaviour.
- Widget tests must cover onboarding choices, privacy wording, capability repair paths, tracker labels, arrival actions, and Android/iOS capability copy.
- Firebase emulator tests must cover provider linking and Firestore user-isolation rules.
- Android integration and manual release tests must exercise reboot rescheduling, notification actions, exact-alarm revocation, Device Admin disarming, strict lock attempts, and lock-screen privacy.
- iOS smoke tests must exercise normal notifications, Google/Apple auth, sync, private notification wording, and the explicit absence of Strict Arrival.

The repository currently contains only the Flutter starter scaffold, so there is no applicable in-repo testing prior art. The plan establishes the initial test conventions rather than copying an existing pattern.

## Out of Scope

- App blocking, kiosk/lock-task mode, Accessibility-based enforcement, forced home navigation, preventing uninstall/disable, or photo-gated dismissal.
- Prayer acceptance, validity, attendance, or automatic worship verification.
- Background location, geofencing, continuous travel tracking, or automatic mosque attendance inference.
- Automatic motion-based completion; any later motion feature may only offer an opt-in suggestion.
- Mosque timetable import or verification; custom fixed times remain user-entered convenience values.
- Payments, subscriptions, social features, content library, generative AI, and broad analytics.
- Per-prayer completion delays, arbitrary calendar rules, and richer tracker analytics.
- iOS equivalents for Android Device Admin locking or full-screen takeover.

## Further Notes

- The product must accurately describe Android constraints: exact alarms and full-screen intents are permission/policy-sensitive, and Device Admin is not a device-wide app-blocking mechanism.
- The README and demo are part of the deliverable. They should show the capability matrix, local-first data flow, strict-mode repair state, tracker terminology, and opt-in sync rather than claiming unsupported parity.
- Pull-request CI should run formatting, static analysis, unit/widget tests, coverage, and an Android debug build. Release CI should create a signed Android artifact and release-check evidence without storing secrets in source control.
- The formal product/technical design remains the source document for calculations, privacy, capability constraints, and portfolio narrative.
