import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../widgets/app_card.dart';
import 'login_screen.dart';
import 'main_shell.dart';

class RegisterScreen extends StatelessWidget {
  const RegisterScreen({super.key});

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
                      const AuthInputField(
                        label: 'Full name',
                        icon: Icons.person_outline,
                        hint: 'Enter your name',
                      ),
                      const SizedBox(height: 16),
                      const AuthInputField(
                        label: 'Email address',
                        icon: Icons.mail_outline,
                        hint: 'you@example.com',
                      ),
                      const SizedBox(height: 16),
                      const AuthInputField(
                        label: 'Password',
                        icon: Icons.lock_outline,
                        hint: 'Create a password',
                        obscure: true,
                      ),
                      const SizedBox(height: 16),
                      const AuthInputField(
                        label: 'Confirm password',
                        icon: Icons.verified_user_outlined,
                        hint: 'Re-enter password',
                        obscure: true,
                      ),
                      const SizedBox(height: 22),
                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: FilledButton.icon(
                          onPressed: () {
                            Navigator.of(context).pushReplacement(
                              MaterialPageRoute<void>(
                                builder: (_) => const MainShell(),
                              ),
                            );
                          },
                          icon: const Icon(Icons.person_add_alt_1),
                          label: const Text('Create Account'),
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
