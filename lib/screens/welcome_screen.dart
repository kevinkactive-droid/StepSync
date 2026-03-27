import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/walk_provider.dart';
import '../providers/auth_provider.dart';
import '../main.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final walkProvider = context.watch<WalkProvider>();
    final authProvider = context.watch<AuthProvider>();

    final name = walkProvider.userProfile?.name ?? 'Guest';
    final weight = walkProvider.userProfile?.weightKg ?? 0.0;

    return Scaffold(
      body: Container(
        padding: const EdgeInsets.all(24.0),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0A0E1A), Color(0xFF1A2035)],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 40),
                const Icon(
                  Icons.directions_walk_rounded,
                  size: 80,
                  color: Color(0xFFE35205),
                ),
                const SizedBox(height: 40),
                Text(
                  'Welcome to StepSync, $name',
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: 0.6,
                  ),
                  textAlign: TextAlign.center,
                ),
                if (weight > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: Text(
                      'Weight: ${weight.toStringAsFixed(1)} kg',
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.white38,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                const SizedBox(height: 18),
                const Text(
                  'Welcome to StepSync your ultimate companion for a healthier lifestyle. Track your steps, monitor your progress, and turn every run into an achievement.',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.white70,
                    height: 1.45,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 60),
                ElevatedButton(
                  onPressed: () {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                          builder: (context) => const MainNavigation()),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFE35205),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Continue',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
