import 'package:flutter/material.dart';

class Disclaimer extends StatelessWidget {
  const Disclaimer({super.key});

  @override
  Widget build(BuildContext context) {
    return const Text(
      'Student project for education only. This is not a medical diagnosis. '
      'If you have symptoms or concerns, talk to a doctor.',
      style: TextStyle(color: Colors.white70, fontSize: 14, height: 1.4),
      textAlign: TextAlign.center,
    );
  }
}
