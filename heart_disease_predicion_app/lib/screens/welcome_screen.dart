import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../models/heart_field.dart';
import '../routes/app_routes.dart';
import '../theme.dart';
import '../widgets/disclaimer.dart';
import '../widgets/ecg.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    const strip = ExcludeSemantics(child: EcgPaper(child: EcgTrace()));

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: systemBars,
      child: Scaffold(
        body: size.width >= 840
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Expanded(child: strip),
                  SizedBox(
                    width: 480,
                    child: Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(40),
                        child: const _Introduction(),
                      ),
                    ),
                  ),
                ],
              )
            : SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height: (size.height * 0.34).clamp(140, 320),
                      child: strip,
                    ),
                    const SafeArea(
                      top: false,
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(20, 28, 20, 24),
                        child: _Introduction(),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _Introduction extends StatelessWidget {
  const _Introduction();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Semantics(
            header: true,
            child: const Text('HeartGuard AI', style: AppText.display),
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Enter 13 results from your heart tests. Two models then estimate '
          'your chance of heart disease.',
          style: AppText.lead,
        ),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: () => Get.toNamed(AppRoutes.inputScreen),
          child: const Text('Enter test results'),
        ),
        const SizedBox(height: 32),
        Semantics(
          header: true,
          child: const Text('What you will be asked for', style: AppText.label),
        ),
        const SizedBox(height: 4),
        for (final section in heartSections)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '${section.title}\n',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  TextSpan(text: section.source, style: AppText.note),
                ],
              ),
              style: AppText.body,
            ),
          ),
        const SizedBox(height: 28),
        const Disclaimer(),
      ],
    );
  }
}
