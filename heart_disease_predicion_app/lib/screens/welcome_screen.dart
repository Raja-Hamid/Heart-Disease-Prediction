import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../routes/app_routes.dart';
import '../widgets/disclaimer.dart';
import '../widgets/gradient_scaffold.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  )..repeat(reverse: true);

  late final Animation<double> _pulse = Tween<double>(
    begin: 1,
    end: 1.15,
  ).animate(_controller);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      centerContent: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ScaleTransition(
            scale: _pulse,
            child: Icon(
              Icons.favorite,
              size: 120,
              color: Colors.redAccent.withAlpha(150),
            ),
          ),
          const SizedBox(height: 16),
          const FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              'HeartGuard AI',
              style: TextStyle(
                fontSize: 42,
                fontWeight: FontWeight.bold,
                color: Colors.white,
                letterSpacing: 1.2,
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Estimate heart disease risk with machine learning',
            style: TextStyle(fontSize: 18, color: Colors.white70, height: 1.5),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 48),
          FilledButton(
            onPressed: () => Get.toNamed(AppRoutes.inputScreen),
            child: const Text('Get Started'),
          ),
          const SizedBox(height: 24),
          const Text(
            'You will need recent results from a check-up, an ECG, an exercise '
            'stress test and a heart scan.',
            style: TextStyle(fontSize: 14, color: Colors.white70, height: 1.4),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          const Disclaimer(),
          const SizedBox(height: 32),
          const Text.rich(
            TextSpan(
              style: TextStyle(fontSize: 14, color: Colors.white70),
              children: [
                TextSpan(text: 'Made by Zooha with lots of '),
                WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: Icon(
                    Icons.favorite,
                    color: Colors.redAccent,
                    size: 18,
                    semanticLabel: 'love',
                  ),
                ),
                TextSpan(text: ' and '),
                WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: Icon(
                    Icons.coffee,
                    color: Color(0xFFE6B17E),
                    size: 18,
                    semanticLabel: 'coffee',
                  ),
                ),
              ],
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
