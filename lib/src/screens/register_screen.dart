import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../widgets/app_card.dart';
import 'login_screen.dart';
import 'main_shell.dart';
import '../services/auth_service.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _authService = AuthService();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _createAccount() async {
    if (_isSubmitting) return;
    if (_passwordController.text != _confirmPasswordController.text) {
      _showMessage('Passwords do not match.', isError: true);
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final user = await _authService.register(
        name: _nameController.text,
        email: _emailController.text,
        password: _passwordController.text,
      );
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => MainShell(currentUser: user)),
      );
    } on AuthException catch (error) {
      _showMessage(error.message, isError: true);
    } catch (_) {
      _showMessage('Unable to create an account right now. Please try again.', isError: true);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError ? AppColors.danger : AppColors.cardAlt,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF07140C), Color(0xFF0C2515)],
              ),
            ),
          ),
          Positioned(
            top: -36,
            right: -42,
            child: Container(
              width: 180,
              height: 180,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.gold.withValues(alpha: 0.13),
              ),
            ),
          ),
          Positioned(
            left: -38,
            top: 116,
            child: Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.freshGreen.withValues(alpha: 0.12),
              ),
            ),
          ),
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Row(
                  children: [
                    IconButton.filledTonal(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back),
                    ),
                    const Spacer(),
                  ],
                ),
                const SizedBox(height: 4),
                const AuthLogoHeader(),
                const SizedBox(height: 30),
                AppCard(
                  color: AppColors.cardAlt,
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Create account',
                        style: TextStyle(
                          color: AppColors.text,
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Start saving scan history and banana variety notes.',
                        style: TextStyle(color: AppColors.muted),
                      ),
                      const SizedBox(height: 26),
                      AuthInputField(
                        label: 'Full name',
                        icon: Icons.person_outline,
                        hint: 'Enter your name',
                        controller: _nameController,
                      ),
                      const SizedBox(height: 16),
                      AuthInputField(
                        label: 'Email address',
                        icon: Icons.mail_outline,
                        hint: 'you@example.com',
                        controller: _emailController,
                      ),
                      const SizedBox(height: 16),
                      AuthInputField(
                        label: 'Password',
                        icon: Icons.lock_outline,
                        hint: 'Create a password',
                        obscure: true,
                        controller: _passwordController,
                      ),
                      const SizedBox(height: 16),
                      AuthInputField(
                        label: 'Confirm password',
                        icon: Icons.verified_user_outlined,
                        hint: 'Re-enter password',
                        obscure: true,
                        controller: _confirmPasswordController,
                      ),
                      const SizedBox(height: 22),
                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: FilledButton.icon(
                          onPressed: _isSubmitting ? null : _createAccount,
                          icon: _isSubmitting
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    color: AppColors.background,
                                  ),
                                )
                              : const Icon(Icons.person_add_alt_1),
                          label: Text(_isSubmitting ? 'Creating Account' : 'Create Account'),
                          style: FilledButton.styleFrom(
                            foregroundColor: AppColors.background,
                            backgroundColor: AppColors.gold.withValues(alpha: 0.95),
                            textStyle: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.gold,
                    textStyle: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  child: const Text('Already have an account? Sign In'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
