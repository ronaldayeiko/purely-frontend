import 'package:flutter/material.dart';
import 'package:marketplace_app/screens/auth/login_screen.dart';
import 'package:marketplace_app/screens/auth/signup_screen.dart';
import 'package:marketplace_app/widgets/primary_button.dart';

/// Black splash from the design: leaf-O logo, headline, Continue.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Expanded(
                child: Center(
                  child: SizedBox(
                    width: 118,
                    height: 118,
                    child: CustomPaint(painter: _LogoPainter()),
                  ),
                ),
              ),
              const Text(
                'Buy and sell,\nright around you.',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 36,
                  fontWeight: FontWeight.w700,
                  height: 1.12,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Thousands of listings from people in Nairobi, Mombasa and Kisumu. Sell in minutes.',
                style: TextStyle(
                  color: Color(0xFF8E8E93),
                  fontSize: 17,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 28),
              PrimaryButton(
                label: 'Continue',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const SignupScreen()),
                ),
              ),
              Center(
                child: TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const LoginScreen(),
                    ),
                  ),
                  child: const Text(
                    'I already have an account',
                    style: TextStyle(color: Color(0xFF0A7CFF), fontSize: 17),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LogoPainter extends CustomPainter {
  const _LogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 100;
    final ring = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 13 * s;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(18 * s, 28 * s, 60 * s, 58 * s),
        Radius.circular(26 * s),
      ),
      ring,
    );
    final leaf = Path()
      ..moveTo(62 * s, 26 * s)
      ..cubicTo(66 * s, 8 * s, 84 * s, 4 * s, 92 * s, 10 * s)
      ..cubicTo(92 * s, 26 * s, 80 * s, 38 * s, 62 * s, 40 * s)
      ..close();
    canvas.drawPath(leaf, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
