import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/khushu_colors.dart';
import '../../../app/theme/khushu_layout.dart';
import '../../../app/theme/khushu_typography.dart';
import '../../../app/widgets/widgets.dart';
import '../../schedule/presentation/schedule_providers.dart';
import '../../schedule/presentation/time_format.dart';
import '../domain/arrival.dart';
import '../domain/check_in.dart';
import '../domain/occurrence.dart';
import 'plan_providers.dart';
import 'rule_format.dart';

/// Deep-pine arrival flow for a single occurrence snapshot.
class ArrivalScreen extends ConsumerStatefulWidget {
  const ArrivalScreen({super.key, required this.occurrenceId});

  final String occurrenceId;

  @override
  ConsumerState<ArrivalScreen> createState() => _ArrivalScreenState();
}

class _ArrivalScreenState extends ConsumerState<ArrivalScreen> {
  var _submitting = false;
  String? _error;

  Future<void> _perform(ArrivalAction action) async {
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await ref
          .read(planCoordinatorProvider)
          .handleArrivalAction(
            occurrenceId: widget.occurrenceId,
            action: action,
          );
      invalidatePlanAndHistory(ref, widget.occurrenceId);
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        setState(() {
          _submitting = false;
          _error = 'Could not save this action. Please try again.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.khushuColors;
    final type = context.khushuType;
    final zones = ref.watch(zoneConverterProvider);
    final promptAsync = ref.watch(arrivalPromptProvider(widget.occurrenceId));
    final now = ref.watch(clockProvider)();
    final primaryButtonStyle = FilledButton.styleFrom(
      backgroundColor: colors.arrivalAction,
      foregroundColor: colors.arrivalActionText,
    );

    // A Focused Arrival may be showing over the lock screen; leaving it
    // stops that, so the rest of the app needs the phone unlocked.
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) ref.read(reminderSchedulerProvider).releaseLockScreen();
      },
      child: Scaffold(
        backgroundColor: colors.arrivalBackground,
        // A close button is kept (unlike the mockup) so Arrival can always be
        // left without answering.
        appBar: AppBar(
          leading: const CloseButton(),
          backgroundColor: Colors.transparent,
          foregroundColor: colors.arrivalText,
          titleSpacing: 0,
          title: Semantics(
            label: "khushu'",
            excludeSemantics: true,
            child: Text(
              "KHUSHU'",
              style: type.wordmark.copyWith(color: colors.arrivalText),
            ),
          ),
          actions: [
            if (promptAsync.value case final prompt?)
              Padding(
                padding: const EdgeInsets.only(right: KhushuSpacing.pageInset),
                child: Center(
                  child: Text(
                    '${prompt.snapshot.prayer.label.toUpperCase()} · '
                    '${formatClock(zones.wallClock(prompt.snapshot.occurrence.timeZone, now))}',
                    style: type.meta.copyWith(color: colors.arrivalTextMuted),
                  ),
                ),
              ),
          ],
        ),
        body: SafeArea(
          child: promptAsync.when(
            loading: () => Center(
              child: CircularProgressIndicator(color: colors.arrivalAction),
            ),
            error: (_, _) => Padding(
              padding: const EdgeInsets.all(KhushuSpacing.pageInset),
              child: Text(
                'Could not load this reminder.',
                style: type.bodyLarge.copyWith(color: colors.arrivalText),
              ),
            ),
            data: (prompt) {
              if (prompt == null) {
                return Padding(
                  padding: const EdgeInsets.all(KhushuSpacing.pageInset),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'This reminder is no longer available.',
                        style: type.bodyLarge.copyWith(
                          color: colors.arrivalText,
                        ),
                      ),
                      const SizedBox(height: KhushuSpacing.sectionGap),
                      FilledButton(
                        style: primaryButtonStyle,
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Back'),
                      ),
                    ],
                  ),
                );
              }

              final snapshot = prompt.snapshot;
              final occurrence = snapshot.occurrence;
              String wall(DateTime instant) =>
                  formatClock(zones.wallClock(occurrence.timeZone, instant));
              final prayer = snapshot.prayer.label;
              // An early plan can bring Arrival before the prayer begins; say
              // so only while that is still true.
              final beforeStart = now.isBefore(occurrence.calculatedStart);

              // Copy per state (mockups 1b/1c). Factual, never a judgement.
              final (eyebrow, headline, body) = switch (prompt.status) {
                PrayerStatus.prayed => (
                  'Check-in recorded',
                  'Recorded.',
                  'Check-in recorded at ${wall(prompt.prayedEvent!.recordedAt)}.',
                ),
                PrayerStatus.preparing => (
                  'Preparation started',
                  'Have you prayed?',
                  'Record it when you are ready. No reply is fine.',
                ),
                PrayerStatus.unresolved when !prompt.canScheduleFollowUpWork =>
                  (
                    'Still open',
                    '$prayer is unresolved.',
                    'Record a check-in when you are ready. Nothing is guessed.',
                  ),
                PrayerStatus.unresolved
                    when prompt.stage == DeliveryTrigger.followUp =>
                  (
                    'Five minutes have passed',
                    'Still room to prepare.',
                    'This is the last reminder for $prayer. Choose whichever '
                        'is true.',
                  ),
                PrayerStatus.unresolved => (
                  beforeStart
                      ? '$prayer begins at ${wall(occurrence.calculatedStart)}'
                      : 'It is time for $prayer',
                  'Make room for prayer.',
                  'A quiet cue to begin preparing. Nothing else needs your '
                      'attention here.',
                ),
              };

              final provenance =
                  'Calculated ${wall(occurrence.calculatedStart)} · window '
                  '${wall(occurrence.calculatedStart)}–${wall(occurrence.windowEnd)}'
                  ' · planned ${wall(occurrence.actionAt)} '
                  '(${describePrayerRule(occurrence.rule)})';

              final hasPreparationAction = prompt.availableActions.contains(
                ArrivalAction.beginPreparation,
              );
              final reminderUsed =
                  prompt.status == PrayerStatus.unresolved &&
                  prompt.stage == DeliveryTrigger.followUp;

              Widget actionButton(ArrivalAction action) {
                final onPressed = _submitting ? null : () => _perform(action);
                return switch (action) {
                  ArrivalAction.beginPreparation => FilledButton(
                    style: primaryButtonStyle,
                    onPressed: onPressed,
                    child: Text(action.label),
                  ),
                  ArrivalAction.prayed when hasPreparationAction =>
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: colors.arrivalText,
                        side: BorderSide(color: colors.arrivalSecondaryBorder),
                      ),
                      onPressed: onPressed,
                      child: Text(action.label),
                    ),
                  ArrivalAction.prayed => FilledButton(
                    style: primaryButtonStyle,
                    onPressed: onPressed,
                    child: Text(action.label),
                  ),
                  ArrivalAction.remindInFiveMinutes => TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: colors.arrivalTextMuted,
                      textStyle: type.meta,
                    ),
                    onPressed: onPressed,
                    child: Text(action.label),
                  ),
                };
              }

              return Stack(
                children: [
                  // Rings risen behind the headline, partly off the edge.
                  const Positioned(
                    right: -110,
                    top: 150,
                    child: KhushuOrbit(
                      size: 300,
                      tone: KhushuBrandTone.arrival,
                    ),
                  ),
                  CustomScrollView(
                    slivers: [
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(
                            KhushuSpacing.pageInset,
                            0,
                            KhushuSpacing.pageInset,
                            KhushuSpacing.xLarge,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Spacer(),
                              KhushuEyebrow(
                                eyebrow,
                                tone: KhushuEyebrowTone.arrival,
                              ),
                              const SizedBox(height: KhushuSpacing.relatedGap),
                              Semantics(
                                header: true,
                                child: Text(
                                  headline,
                                  style: type.displayArrivalLarge.copyWith(
                                    color: colors.arrivalText,
                                  ),
                                ),
                              ),
                              const SizedBox(height: KhushuSpacing.relatedGap),
                              Text(
                                body,
                                style: type.bodyLarge.copyWith(
                                  color: colors.arrivalTextMuted,
                                ),
                              ),
                              if (prompt.prayedEvent?.timing
                                  case final timing?) ...[
                                const SizedBox(height: KhushuSpacing.small),
                                Text(
                                  timing.label,
                                  style: type.body.copyWith(
                                    color: colors.arrivalTextMuted,
                                  ),
                                ),
                              ],
                              const SizedBox(height: KhushuSpacing.relatedGap),
                              Text(
                                provenance,
                                key: const Key('arrival-provenance'),
                                style: type.meta.copyWith(
                                  color: colors.arrivalTextMuted,
                                ),
                              ),
                              if (_error != null) ...[
                                const SizedBox(
                                  height: KhushuSpacing.relatedGap,
                                ),
                                _ErrorNote(_error!),
                              ],
                              const Spacer(),
                              const SizedBox(height: KhushuSpacing.sectionGap),
                              if (prompt.status == PrayerStatus.prayed)
                                FilledButton(
                                  style: primaryButtonStyle,
                                  onPressed: () => Navigator.of(context).pop(),
                                  child: const Text('Done'),
                                )
                              else
                                for (final (i, action)
                                    in prompt.availableActions.indexed) ...[
                                  if (i > 0)
                                    const SizedBox(height: KhushuSpacing.small),
                                  actionButton(action),
                                ],
                              if (reminderUsed)
                                Padding(
                                  padding: const EdgeInsets.only(
                                    top: KhushuSpacing.medium,
                                  ),
                                  child: Center(
                                    child: KhushuEyebrow(
                                      'Reminder already used',
                                      tone: KhushuEyebrowTone.arrival,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ErrorNote extends StatelessWidget {
  const _ErrorNote(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = context.khushuColors;
    return Container(
      padding: const EdgeInsets.all(KhushuSpacing.medium),
      decoration: BoxDecoration(
        border: Border.all(color: colors.arrivalSecondaryBorder),
        borderRadius: KhushuRadii.button,
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, size: 18, color: colors.arrivalText),
          const SizedBox(width: KhushuSpacing.small),
          Expanded(
            child: Text(
              message,
              style: context.khushuType.body.copyWith(
                color: colors.arrivalText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
