import 'dart:async';
import 'package:flutter/material.dart';

class SplashPage extends StatefulWidget {
  final VoidCallback onSplashComplete;

  const SplashPage({super.key, required this.onSplashComplete});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  @override
  void initState() {
    super.initState();
    // Simulate splash delay
    Timer(const Duration(seconds: 3), () {
      widget.onSplashComplete();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Spacer(),
            // Logo / App Name
            const Text(
              'LoanMama',
              style: TextStyle(
                fontSize: 40,
                fontWeight: FontWeight.bold,
                color: Colors.deepPurple,
              ),
            ),
            const SizedBox(height: 20),
            const CircularProgressIndicator(),
            const Spacer(),
            // Footer
            const Padding(
              padding: EdgeInsets.only(bottom: 24.0),
              child: Text(
                'Powered by Lightning Developers',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
