// Account-creation form; delegates validation and Firebase account creation
// to AuthService rather than implementing authentication in the widget.
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'login_screen.dart';
import 'main_shell.dart';
import '../services/auth_service.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, required this.onThemeChanged});

  final ValueChanged<bool> onThemeChanged;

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
        MaterialPageRoute<void>(
          builder:
              (_) => MainShell(
                currentUser: user,
                onThemeChanged: widget.onThemeChanged,
              ),
        ),
      );
    } on AuthException catch (error) {
      _showMessage(error.message, isError: true);
    } catch (_) {
      _showMessage(
        'Unable to create an account right now. Please try again.',
        isError: true,
      );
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
          Positioned.fill(
            child: Image.asset(
              'assets/images/front_wallpaper.png',
              fit: BoxFit.cover,
              cacheWidth: 1000,
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.isLightMode
                        ? Color(0x99F5F8F2)
                        : Color(0x9907140C),
                    AppColors.isLightMode
                        ? Color(0xCCF5F8F2)
                        : Color(0xB307140C),
                    AppColors.isLightMode
                        ? Color(0xFFF5F8F2)
                        : Color(0xF207140C),
                  ],
                  stops: [0, 0.48, 1],
                ),
              ),
            ),
          ),
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
              children: [
                Row(
                  children: [
                    IconButton.filledTonal(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: Icon(Icons.arrow_back),
                    ),
                    Spacer(),
                  ],
                ),
                SizedBox(height: 4),
                const AuthEntrance(child: AuthLogoHeader()),
                SizedBox(height: 18),
                AuthEntrance(
                  delay: const Duration(milliseconds: 90),
                  child: AuthGlassPanel(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Create account',
                          style: TextStyle(
                            color: AppColors.text,
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Start saving scan history and banana variety notes.',
                          style: TextStyle(color: AppColors.muted),
                        ),
                        SizedBox(height: 26),
                        AuthInputField(
                          label: 'Full name',
                          icon: Icons.person_outline,
                          hint: 'Enter your name',
                          controller: _nameController,
                        ),
                        SizedBox(height: 16),
                        AuthInputField(
                          label: 'Email address',
                          icon: Icons.mail_outline,
                          hint: 'you@example.com',
                          controller: _emailController,
                        ),
                        SizedBox(height: 16),
                        AuthInputField(
                          label: 'Password',
                          icon: Icons.lock_outline,
                          hint: 'Create a password',
                          obscure: true,
                          controller: _passwordController,
                        ),
                        SizedBox(height: 16),
                        AuthInputField(
                          label: 'Confirm password',
                          icon: Icons.verified_user_outlined,
                          hint: 'Re-enter password',
                          obscure: true,
                          controller: _confirmPasswordController,
                        ),
                        SizedBox(height: 22),
                        SizedBox(
                          width: double.infinity,
                          height: 56,
                          child: FilledButton.icon(
                            onPressed: _isSubmitting ? null : _createAccount,
                            icon:
                                _isSubmitting
                                    ? SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.2,
                                        color: AppColors.background,
                                      ),
                                    )
                                    : Icon(Icons.person_add_alt_1),
                            label: Text(
                              _isSubmitting
                                  ? 'Creating Account'
                                  : 'Create Account',
                            ),
                            style: FilledButton.styleFrom(
                              foregroundColor: AppColors.background,
                              backgroundColor: AppColors.gold.withValues(
                                alpha: 0.95,
                              ),
                              textStyle: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: 22),
                AuthEntrance(
                  delay: const Duration(milliseconds: 170),
                  child: TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.gold,
                      textStyle: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    child: Text('Already have an account? Sign In'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
