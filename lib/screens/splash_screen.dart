import 'package:flutter/material.dart';

import '../core/theme.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) => const Scaffold(
        backgroundColor: AppColors.primary,
        body: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.sports_esports, color: Colors.white, size: 72),
            SizedBox(height: 12),
            Text('Aetherix',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.w800)),
            SizedBox(height: 4),
            Text('Marketplace Akun Game',
                style: TextStyle(color: Colors.white70)),
            SizedBox(height: 28),
            SizedBox(
                height: 24,
                width: 24,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: Colors.white)),
          ]),
        ),
      );
}
