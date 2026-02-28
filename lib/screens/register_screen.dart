import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import 'login_screen.dart';
import 'verify_email_screen.dart';
import 'package:part_1/utils/route_animation.dart';
import 'package:part_1/theme/app_colors.dart';
import 'package:part_1/config/api_config.dart';
import 'package:shared_preferences/shared_preferences.dart';


class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _pass = TextEditingController();
  final _confirm = TextEditingController();

  bool _obscurePass = true;
  bool _obscureConfirm = true;
  bool _loading = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _address.dispose();
    _pass.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _showSnack(String text, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: error ? AppColors.error : AppColors.success,
      ),
    );
  }

  String? _validatePassword(String value) {
    if (value.contains(' ')) {
      return 'Password must not contain spaces';
    }
    if (value.length < 6) {
      return 'Password must be at least 6 characters long';
    }
    if (!RegExp(r'[0-9]').hasMatch(value)) {
      return 'Password must contain at least one number';
    }
    if (!RegExp(r'[!@#$%^&*(),.?":{}|<>]').hasMatch(value)) {
      return 'Password must contain at least one special character';
    }
    return null;
  }

  // ===============================
  // REGISTER FLOW (FIXED)
  // ===============================
  Future<void> _register() async {
    if (_loading) return;

    final name = _name.text.trim();
    final email = _email.text.trim();
    final phone = _phone.text.trim();
    final address = _address.text.trim();
    final pass = _pass.text.trim();
    final confirm = _confirm.text.trim();

    if ([name, email, phone, address, pass, confirm].any((v) => v.isEmpty)) {
      _showSnack('Please fill in all fields', error: true);
      return;
    }

    final passwordError = _validatePassword(pass);
    if (passwordError != null) {
      _showSnack(passwordError, error: true);
      return;
    }

    if (pass != confirm) {
      _showSnack('Passwords do not match', error: true);
      return;
    }

    setState(() => _loading = true);

    try {
      // 1. Create Firebase user
      final cred = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
        email: email,
        password: pass,
      );

      final user = cred.user;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('pending_name', name);
      await prefs.setString('pending_phone', phone);
      await prefs.setString('pending_address', address);

      if (user == null) {
        throw Exception('Registration failed');
      }

      // 3. Send verification email
      await user.sendEmailVerification();

      // 4. Sign out (force verify flow)
      await FirebaseAuth.instance.signOut();

      if (!mounted) return;

      _showSnack('Verification email sent to $email');

      // 5. Go to verify screen
      Navigator.pushReplacement(
        context,
        smoothRoute(
          VerifyEmailSentScreen(email: email),
        ),
      );
    } on FirebaseAuthException catch (e) {
      if (e.code == 'email-already-in-use') {
        _showSnack(
          'Email already registered. Please login instead.',
          error: true,
        );
        return;
      }
      _showSnack(e.message ?? 'Registration failed', error: true);
    } catch (e) {
      _showSnack('Error: $e', error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ===============================
  // UI
  // ===============================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new,
              color: AppColors.primary),
          onPressed: () {
            Navigator.pushReplacement(
              context,
              smoothRoute(const LoginScreen(), fromRight: false),
            );
          },
        ),
        title: const Text(
          'Sign Up',
          style: TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(
                  Icons.volunteer_activism,
                  size: 58,
                  color: AppColors.primary,
                ),
                const SizedBox(height: 20),
                _field(
                    _name,
                    'Full Name',
                    Icons.person_outline,
                    helper: 'Please enter your real name. This cannot be changed later.',
                  ),
                _field(_email, 'Email', Icons.email_outlined,
                    keyboard: TextInputType.emailAddress),
                _field(_phone, 'Phone Number', Icons.phone_outlined,
                    keyboard: TextInputType.phone),
                _field(_address, 'Address', Icons.home_outlined),
                _field(
                    _pass,
                    'Password',
                    Icons.lock_outline,
                    obscure: _obscurePass,
                    toggle: () => setState(() => _obscurePass = !_obscurePass),
                  ),
                _field(
                  _confirm,
                  'Confirm Password',
                  Icons.lock_person_outlined,
                  obscure: _obscureConfirm,
                  toggle: () =>
                      setState(() => _obscureConfirm = !_obscureConfirm),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'Already have an account?',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey,
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.pushReplacement(
                          context,
                          smoothRoute(const LoginScreen()),
                        );
                      },
                      child: const Text(
                        'Login',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 30),
                _loading
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primary,
                        ),
                      )
                    : SizedBox(
                        height: 52,
                        child: ElevatedButton(
                          onPressed: _register,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: const Text(
                            'Sign Up',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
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

  Widget _field(
    TextEditingController c,
    String label,
    IconData icon, {
    bool obscure = false,
    VoidCallback? toggle,
    TextInputType? keyboard,
    String? helper,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextField(
        controller: c,
        obscureText: obscure,
        keyboardType: keyboard,
        decoration: InputDecoration(
          labelText: label,
          helperText: helper,
          prefixIcon: Icon(icon, color: AppColors.primary),
          suffixIcon: toggle != null
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(
                    Icons.info_outline,
                    color: AppColors.primary,
                  ),
                  onPressed: () {
                    showDialog(
                      context: context,
                      builder: (_) => AlertDialog(
                        title: const Text('Password Requirements'),
                        content: const Text(
                          'Password must:\n'
                          '• Be at least 6 characters\n'
                          '• Include a number\n'
                          '• Include a special character\n'
                          '• Contain no spaces',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text('OK'),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                IconButton(
                  icon: Icon(
                    obscure
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    color: AppColors.primary,
                  ),
                  onPressed: toggle,
                ),
              ],
            )
          : null,
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }
}
