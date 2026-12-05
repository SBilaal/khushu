import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/khushu_colors.dart';
import '../../../app/theme/khushu_layout.dart';
import '../../../app/theme/khushu_typography.dart';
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
    final primaryButtonStyle = FilledButton.styleFrom(
      backgroundColor: colors.arrivalAction,
      foregroundColor: colors.arrivalActionText,
    );

    return Scaffold(
      backgroundColor: colors.arrivalBackground,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: colors.arrivalText,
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
                      style: type.bodyLarge.copyWith(color: colors.arrivalText),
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
            final startWall = zones.wallClock(
              occurrence.timeZone,
              occurrence.calculatedStart,
            );
            final endWall = zones.wallClock(
              occurrence.timeZone,
              occurrence.windowEnd,
            );
            final actionWall = zones.wallClock(
              occurrence.timeZone,
              occurrence.actionAt,
            );

            final eyebrow = prompt.status == PrayerStatus.prayed
                ? 'CHECK-IN RECORDED'
                : switch (prompt.stage) {
                    DeliveryTrigger.arrival => 'ARRIVAL REMINDER',
                    DeliveryTrigger.followUp => 'FIVE-MINUTE FOLLOW-UP',
                    DeliveryTrigger.completionPrompt => 'COMPLETION CHECK-IN',
                  };

            final guidance = switch (prompt.status) {
              PrayerStatus.prayed =>
                'Check-in recorded at '
                    '${formatClock(zones.wallClock(occurrence.timeZone, prompt.prayedEvent!.recordedAt))}.',
              PrayerStatus.preparing =>
                'Have you finished ${snapshot.prayer.label}? Record a '
                    'voluntary check-in when ready.',
              PrayerStatus.unresolved =>
                prompt.stage == DeliveryTrigger.followUp
                    ? 'Your five-minute follow-up. Begin preparation or '
                          'record a check-in when you are ready.'
                    : !prompt.canScheduleFollowUpWork
                    ? 'Record a voluntary check-in for this occurrence when '
                          'ready.'
                    : 'Take a moment to step away when you are ready.',
            };

            final hasPreparationAction = prompt.availableActions.contains(
              ArrivalAction.beginPreparation,
            );

            return SingleChildScrollView(
              padding: const EdgeInsets.all(KhushuSpacing.pageInset),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    eyebrow,
                    style: type.eyebrow.copyWith(
                      color: colors.arrivalTextMuted,
                    ),
                  ),
                  const SizedBox(height: KhushuSpacing.medium),
                  Text(
                    snapshot.prayer.label,
                    style: type.displayArrival.copyWith(
                      color: colors.arrivalText,
                    ),
                  ),
                  const SizedBox(height: KhushuSpacing.small),
                  Text(
                    '${formatLongDate(occurrence.localDate.year, occurrence.localDate.month, occurrence.localDate.day)} · '
                    'Calculated ${formatClock(startWall)} · '
                    'Window ${formatClock(startWall)}–${formatClock(endWall)}',
                    style: type.meta.copyWith(color: colors.arrivalTextMuted),
                  ),
                  const SizedBox(height: KhushuSpacing.xSmall),
                  Text(
                    'Planned ${formatClock(actionWall)} (${describePrayerRule(occurrence.rule)})',
                    style: type.meta.copyWith(color: colors.arrivalTextMuted),
                  ),
                  const SizedBox(height: KhushuSpacing.sectionGap),
                  Divider(color: colors.arrivalDivider),
                  const SizedBox(height: KhushuSpacing.sectionGap),
                  Text(
                    guidance,
                    style: type.bodyLarge.copyWith(color: colors.arrivalText),
                  ),
                  if (prompt.prayedEvent?.timing case final timing?) ...[
                    const SizedBox(height: KhushuSpacing.small),
                    Text(
                      timing.label,
                      style: type.body.copyWith(color: colors.arrivalTextMuted),
                    ),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: KhushuSpacing.relatedGap),
                    Container(
                      padding: const EdgeInsets.all(KhushuSpacing.medium),
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: colors.arrivalSecondaryBorder,
                        ),
                        borderRadius: KhushuRadii.button,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.error_outline,
                            size: 18,
                            color: colors.arrivalText,
                          ),
                          const SizedBox(width: KhushuSpacing.small),
                          Expanded(
                            child: Text(
                              _error!,
                              style: type.body.copyWith(
                                color: colors.arrivalText,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: KhushuSpacing.xxLarge),
                  if (prompt.status == PrayerStatus.prayed)
                    FilledButton(
                      style: primaryButtonStyle,
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Done'),
                    )
                  else
                    for (final action in prompt.availableActions) ...[
                      switch (action) {
                        ArrivalAction.beginPreparation => FilledButton(
                          style: primaryButtonStyle,
                          onPressed: _submitting
                              ? null
                              : () => _perform(action),
                          child: Text(action.label),
                        ),
                        ArrivalAction.prayed =>
                          hasPreparationAction
                              ? OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: colors.arrivalText,
                                    side: BorderSide(
                                      color: colors.arrivalSecondaryBorder,
                                    ),
                                  ),
                                  onPressed: _submitting
                                      ? null
                                      : () => _perform(action),
                                  child: Text(action.label),
                                )
                              : FilledButton(
                                  style: primaryButtonStyle,
                                  onPressed: _submitting
                                      ? null
                                      : () => _perform(action),
                                  child: Text(action.label),
                                ),
                        ArrivalAction.remindInFiveMinutes => TextButton(
                          style: TextButton.styleFrom(
                            foregroundColor: colors.arrivalTextMuted,
                          ),
                          onPressed: _submitting
                              ? null
                              : () => _perform(action),
                          child: Text(action.label),
                        ),
                      },
                      const SizedBox(height: KhushuSpacing.small),
                    ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
