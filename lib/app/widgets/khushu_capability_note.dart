import 'package:flutter/material.dart';
import 'package:khushu/app/theme/khushu_colors.dart';
import 'package:khushu/app/theme/khushu_layout.dart';
import 'package:khushu/app/theme/khushu_typography.dart';

/// A quiet factual line about what this phone allows (exact timing, full
/// screen), with an optional link to the setting that changes it. Not an
/// error: reminders still arrive.
class KhushuCapabilityNote extends StatelessWidget {
  const KhushuCapabilityNote({super.key, required this.text, this.action});

  final String text;
  final ({String label, VoidCallback onPressed})? action;

  @override
  Widget build(BuildContext context) {
    final type = context.khushuType;
    final colors = context.khushuColors;
    return Padding(
      padding: const EdgeInsets.only(top: KhushuSpacing.medium),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(text, style: type.body.copyWith(color: colors.textSupport)),
          if (action case (:final label, :final onPressed))
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: colors.textEmphasis,
                padding: EdgeInsets.zero,
              ),
              onPressed: onPressed,
              child: Text(label),
            ),
        ],
      ),
    );
  }
}
