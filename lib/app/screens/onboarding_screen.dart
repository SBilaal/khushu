import 'package:flutter/material.dart';
import 'package:khushu/app/theme/khushu_layout.dart';
import 'package:khushu/app/theme/khushu_typography.dart';

/// Placeholder only: no location, profile or setup decisions are made here.
class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Onboarding')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(KhushuSpacing.pageInset),
        children: [
          Text(
            'Make room for prayer.',
            style: context.khushuType.displayWelcome,
          ),
          const SizedBox(height: KhushuSpacing.relatedGap),
          const Text('Your setup will begin here.'),
          const SizedBox(height: KhushuSpacing.sectionGap),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('View Today'),
          ),
        ],
      ),
    ),
  );
}
