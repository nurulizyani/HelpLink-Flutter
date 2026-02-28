import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'login_screen.dart';
import 'package:part_1/theme/app_colors.dart';

class VerifyEmailSentScreen extends StatefulWidget {
  final String email;

  const VerifyEmailSentScreen({
    super.key,
    required this.email,
  });

  @override
  State<VerifyEmailSentScreen> createState() =>
      _VerifyEmailSentScreenState();
}

class _VerifyEmailSentScreenState
    extends State<VerifyEmailSentScreen> {

  bool _canResend = true;
  bool _sending = false;

  // =============================
  // RESEND EMAIL (MANUAL ONLY)
  // =============================
  Future<void> _resendEmail() async {
    if (_sending) return;

    setState(() {
      _sending = true;
      _canResend = false;
    });

    try {
      // User MUST login again before resend
      _showSnack(
        'Please login again to resend verification email.',
      );
    } finally {
      await Future.delayed(const Duration(seconds: 10));
      if (mounted) {
        setState(() {
          _sending = false;
          _canResend = true;
        });
      }
    }
  }

  // =============================
  // SNACK
  // =============================
  void _showSnack(
    String msg, {
    bool error = false,
  }) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor:
            error ? AppColors.error : AppColors.primary,
      ),
    );
  }

  // =============================
  // UI
  // =============================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.email_outlined,
                  size: 90,
                  color: AppColors.primary,
                ),
                const SizedBox(height: 24),

                const Text(
                  'Verify Your Email',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 14),

                Text(
                  'A verification email has been sent to:\n${widget.email}\n\n'
                  'Please verify your email before logging in.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                ),

                const SizedBox(height: 30),

                ElevatedButton(
                  onPressed: () {
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const LoginScreen(),
                      ),
                      (_) => false,
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text('Back to Login'),
                ),

                const SizedBox(height: 12),

                TextButton(
                  onPressed: _canResend ? _resendEmail : null,
                  child: const Text(
                    'Didn’t receive email?',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
