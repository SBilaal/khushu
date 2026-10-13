import 'package:flutter/material.dart';
import 'package:khushu/app/theme/khushu_layout.dart';
import 'package:khushu/app/theme/khushu_typography.dart';

/// Navigation destination only; the schedule will be built in a later ticket.
class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("khushu'"),
        actions: [
          IconButton(
            tooltip: 'Appearance preview',
            icon: const Icon(Icons.palette_outlined),
            onPressed: () => Navigator.of(context).pushNamed('/preview'),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(KhushuSpacing.pageInset),
          children: [
            Text('Today', style: context.khushuType.displayWelcome),
            const SizedBox(height: KhushuSpacing.relatedGap),
            const Text('Make room for prayer.'),
            const SizedBox(height: KhushuSpacing.sectionGap),
            FilledButton(
              onPressed: () => Navigator.of(context).pushNamed('/onboarding'),
              child: const Text('Get started'),
            ),
          ],
        ),
      ),
    );
  }
}
