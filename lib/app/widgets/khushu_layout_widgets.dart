import 'package:flutter/material.dart';
import 'package:khushu/app/theme/khushu_colors.dart';
import 'package:khushu/app/theme/khushu_layout.dart';
import 'package:khushu/app/theme/khushu_typography.dart';

/// Where an eyebrow sits, which decides its colour.
enum KhushuEyebrowTone { standard, focus, muted, arrival }

/// A small uppercase DM Mono kicker above a heading or section.
///
/// Author [text] in sentence case; it is uppercased for display while
/// screen readers keep the original casing.
class KhushuEyebrow extends StatelessWidget {
  const KhushuEyebrow(
    this.text, {
    super.key,
    this.tone = KhushuEyebrowTone.standard,
  });

  final String text;
  final KhushuEyebrowTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = context.khushuColors;
    final color = switch (tone) {
      KhushuEyebrowTone.standard => colors.textEmphasis,
      KhushuEyebrowTone.focus => colors.accentOnFocus,
      KhushuEyebrowTone.muted => colors.textSupport,
      KhushuEyebrowTone.arrival => colors.arrivalTextMuted,
    };
    return Semantics(
      label: text,
      excludeSemantics: true,
      child: Text(
        text.toUpperCase(),
        style: context.khushuType.eyebrow.copyWith(color: color),
      ),
    );
  }
}

/// A section title with an optional quiet forward link, such as
/// "Today’s rhythm · Full schedule".
class KhushuSectionHeading extends StatelessWidget {
  const KhushuSectionHeading({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
    this.serif = false,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Literata section title instead of the compact sans label.
  final bool serif;

  @override
  Widget build(BuildContext context) {
    final type = context.khushuType;
    final colors = context.khushuColors;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: KhushuSpacing.touchMin),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                style: serif
                    ? type.titleSection
                    : type.label.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ),
          if (actionLabel != null)
            Flexible(
              // Flexible hands the link up to half the row; keep it at the
              // trailing edge rather than centred in that half.
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(
                  onPressed: onAction,
                  style: TextButton.styleFrom(
                    foregroundColor: colors.textEmphasis,
                    textStyle: type.meta,
                    padding: const EdgeInsets.symmetric(
                      horizontal: KhushuSpacing.small,
                    ),
                  ),
                  child: Text(actionLabel!, textAlign: TextAlign.end),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// One settings entry: a label, optional factual support text, and a
/// trailing value and/or control. The whole row is the touch target.
///
/// Rows sit directly on the page and carry their own bottom hairline; put a
/// top [Divider] above the first row of a group.
class KhushuSettingsRow extends StatelessWidget {
  const KhushuSettingsRow({
    super.key,
    required this.label,
    this.support,
    this.value,
    this.trailing,
    this.onTap,
  });

  final String label;
  final String? support;
  final String? value;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final type = context.khushuType;
    final colors = context.khushuColors;
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: type.body.copyWith(fontWeight: FontWeight.w600)),
        if (support != null) ...[
          const SizedBox(height: 2),
          Text(
            support!,
            style: type.label.copyWith(
              fontWeight: FontWeight.w400,
              color: colors.textSupport,
            ),
          ),
        ],
      ],
    );
    final valueText = value == null
        ? null
        : Text(
            value!,
            textAlign: TextAlign.end,
            style: type.meta.copyWith(color: colors.textSupport),
          );
    // At large text a value or control beside the label would squeeze it
    // into a narrow column, breaking words, so they move under it instead.
    final stacked =
        (value != null || trailing != null) &&
        MediaQuery.textScalerOf(context).scale(10) > 13;
    final row = Container(
      constraints: const BoxConstraints(minHeight: 56),
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.divider)),
      ),
      child: stacked
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                words,
                const SizedBox(height: 2),
                Row(
                  children: [
                    if (value != null)
                      Expanded(
                        child: Text(
                          value!,
                          style: type.meta.copyWith(color: colors.textSupport),
                        ),
                      )
                    else
                      const Spacer(),
                    if (trailing != null) ...[
                      const SizedBox(width: KhushuSpacing.large),
                      trailing!,
                    ],
                  ],
                ),
              ],
            )
          : Row(
              children: [
                Expanded(child: words),
                if (valueText != null) ...[
                  const SizedBox(width: KhushuSpacing.large),
                  // Align fills the Flexible's share so a short value sits
                  // on the row's trailing edge rather than at the start of
                  // its half.
                  Flexible(
                    child: Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: valueText,
                    ),
                  ),
                ],
                if (trailing != null) ...[
                  const SizedBox(width: KhushuSpacing.large),
                  trailing!,
                ],
              ],
            ),
    );
    if (onTap == null) return MergeSemantics(child: row);
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(onTap: onTap, child: row),
      ),
    );
  }
}
