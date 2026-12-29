import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../models/heart_field.dart';
import '../routes/app_routes.dart';
import '../theme.dart';
import '../widgets/disclaimer.dart';
import '../widgets/ember_heart.dart';
import '../widgets/ember_page.dart';
import 'input_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);

    return EmberPage(
      child: size.width >= 840
          ? Row(
              children: [
                const Expanded(
                  child: Padding(
                    padding: EdgeInsets.all(40),
                    child: EmberHeart(),
                  ),
                ),
                const Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.symmetric(vertical: 40),
                      child: PageColumn(child: _Introduction()),
                    ),
                  ),
                ),
              ],
            )
          : SingleChildScrollView(
              // Not a SafeArea, which would cut off the glow.
              padding: MediaQuery.paddingOf(context),
              child: Column(
                children: [
                  SizedBox(
                    height: (size.height * 0.42).clamp(170, 420),
                    child: const EmberHeart(),
                  ),
                  const SizedBox(height: 12),
                  const PageColumn(child: _Introduction()),
                  const SizedBox(height: 20),
                ],
              ),
            ),
    );
  }
}

class _Introduction extends StatelessWidget {
  const _Introduction();

  /// Opens the questions with every answer filled in.
  Future<void> _chooseExample(BuildContext context) async {
    final example = await showModalBottomSheet<Map<String, num>>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 24),
          child: PageColumn(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Try an example', style: AppText.question),
                const SizedBox(height: 8),
                const Text(
                  'All 13 answers are filled in for you. You can change them.',
                  style: AppText.lead,
                ),
                const SizedBox(height: 20),
                OutlinedButton(
                  onPressed: () => Navigator.pop(context, lowRiskSample),
                  child: const Text('Low-risk example'),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () => Navigator.pop(context, highRiskSample),
                  child: const Text('High-risk example'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (example != null) {
      Get.to<void>(() => InputScreen(example: example));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('HeartGuard AI', style: AppText.label),
        const SizedBox(height: 10),
        const BigTitle('Know your heart a little better'),
        const SizedBox(height: 14),
        const Text(
          'Answer 13 questions from your heart tests. Two models then estimate '
          'your chance of heart disease.',
          style: AppText.lead,
        ),
        const SizedBox(height: 26),
        EmberButton(
          label: 'Begin',
          onPressed: () => Get.toNamed(AppRoutes.inputScreen),
        ),
        const SizedBox(height: 6),
        TextButton(
          onPressed: () => _chooseExample(context),
          child: const Text('Try an example'),
        ),
        const SizedBox(height: 10),
        const Disclaimer(),
      ],
    );
  }
}
