// Sign-in interface, Google sign-in entry, and password-reset flow.
import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../theme/app_colors.dart';
import 'main_shell.dart';
import 'register_screen.dart';
import '../services/auth_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.onThemeChanged});

  final ValueChanged<bool> onThemeChanged;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _authService = AuthService();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);
    try {
      final user = await _authService.signIn(
        email: _emailController.text,
        password: _passwordController.text,
      );
      if (!mounted) return;
      _openMainShell(user);
    } on AuthException catch (error) {
      _showMessage(error.message, isError: true);
    } catch (_) {
      _showMessage(
        'Unable to sign in right now. Please try again.',
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _signInWithGoogle() async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);
    try {
      final user = await _authService.signInWithGoogle();
      if (!mounted || user == null) return;
      _openMainShell(user);
    } on AuthException catch (error) {
      _showMessage(error.message, isError: true);
    } catch (_) {
      _showMessage(
        'Unable to sign in with Google right now. Please try again.',
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _forgotPassword() async {
    if (_isSubmitting) return;
    final email = await showDialog<String>(
      context: context,
      builder:
          (_) =>
              _PasswordResetDialog(initialEmail: _emailController.text.trim()),
    );
    if (email == null || !mounted) return;

    setState(() => _isSubmitting = true);
    try {
      await _authService.sendPasswordResetEmail(email);
      _showMessage(
        'If an account uses that email, a reset link has been sent. Check your inbox and spam folder.',
      );
    } on AuthException catch (error) {
      _showMessage(error.message, isError: true);
    } catch (_) {
      _showMessage(
        'Unable to send the reset email right now. Please try again.',
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _openMainShell(AppUser user) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder:
            (_) => MainShell(
              currentUser: user,
              onThemeChanged: widget.onThemeChanged,
            ),
      ),
    );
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
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
              children: [
                SizedBox(height: 10),
                const AuthEntrance(child: _LogoHeader()),
                SizedBox(height: 22),
                AuthEntrance(
                  delay: const Duration(milliseconds: 90),
                  child: AuthGlassPanel(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Welcome back',
                          style: TextStyle(
                            color: AppColors.text,
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Sign in to continue identifying Malaysian banana varieties.',
                          style: TextStyle(color: AppColors.muted),
                        ),
                        SizedBox(height: 26),
                        _InputField(
                          label: 'Email address',
                          icon: Icons.mail_outline,
                          hint: 'you@example.com',
                          controller: _emailController,
                        ),
                        SizedBox(height: 16),
                        _InputField(
                          label: 'Password',
                          icon: Icons.lock_outline,
                          hint: 'Enter your password',
                          obscure: true,
                          controller: _passwordController,
                        ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: _isSubmitting ? null : _forgotPassword,
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.mint,
                              textStyle: TextStyle(fontWeight: FontWeight.w700),
                            ),
                            child: Text('Forgot password?'),
                          ),
                        ),
                        SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          height: 56,
                          child: FilledButton.icon(
                            onPressed: _isSubmitting ? null : _signIn,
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
                                    : Icon(Icons.login),
                            label: Text(
                              _isSubmitting ? 'Signing In' : 'Sign In',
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
                        SizedBox(height: 18),
                        OutlinedButton.icon(
                          onPressed: _isSubmitting ? null : _signInWithGoogle,
                          icon: Text(
                            'G',
                            style: TextStyle(
                              color: Color(0xFF4285F4),
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          label: Text('Continue with Google'),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(52),
                            foregroundColor: AppColors.text,
                            backgroundColor: AppColors.card.withValues(
                              alpha: 0.12,
                            ),
                            side: BorderSide(color: AppColors.glassBorder),
                          ),
                        ),
                        SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed:
                              _isSubmitting
                                  ? null
                                  : () => _showMessage(
                                    'Biometric login will be available in a future update.',
                                  ),
                          icon: Icon(Icons.fingerprint),
                          label: Text('Use Biometric Login'),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(52),
                            foregroundColor: AppColors.mint,
                            backgroundColor: AppColors.card.withValues(
                              alpha: 0.12,
                            ),
                            side: BorderSide(color: AppColors.glassBorder),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: 26),
                AuthEntrance(
                  delay: const Duration(milliseconds: 170),
                  child: TextButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder:
                              (_) => RegisterScreen(
                                onThemeChanged: widget.onThemeChanged,
                              ),
                        ),
                      );
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.gold,
                      textStyle: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    child: Text("Don't have an account? Sign Up"),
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

class AuthEntrance extends StatefulWidget {
  const AuthEntrance({
    super.key,
    required this.child,
    this.delay = Duration.zero,
  });

  final Widget child;
  final Duration delay;

  @override
  State<AuthEntrance> createState() => _AuthEntranceState();
}

class _AuthEntranceState extends State<AuthEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<Offset> _position;
  Timer? _delayTimer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 460),
    );
    final curve = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _opacity = curve;
    _position = Tween<Offset>(
      begin: const Offset(0, 0.035),
      end: Offset.zero,
    ).animate(curve);

    if (widget.delay == Duration.zero) {
      _controller.forward();
    } else {
      _delayTimer = Timer(widget.delay, () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: SlideTransition(position: _position, child: widget.child),
    );
  }
}

class _PasswordResetDialog extends StatefulWidget {
  const _PasswordResetDialog({required this.initialEmail});

  final String initialEmail;

  @override
  State<_PasswordResetDialog> createState() => _PasswordResetDialogState();
}

class _PasswordResetDialogState extends State<_PasswordResetDialog> {
  late final TextEditingController _emailController;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(text: widget.initialEmail);
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  void _submit() => Navigator.of(context).pop(_emailController.text);

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      title: Text(
        'Reset password',
        style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w900),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Enter the email for your email/password account. For Google accounts, use Continue with Google.",
            style: TextStyle(color: AppColors.muted, height: 1.4),
          ),
          SizedBox(height: 16),
          TextField(
            controller: _emailController,
            autofocus: true,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            style: TextStyle(color: AppColors.text),
            decoration: InputDecoration(
              labelText: 'Email address',
              prefixIcon: Icon(Icons.mail_outline),
              border: OutlineInputBorder(),
            ),
            onSubmitted: (_) => _submit(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submit,
          style: FilledButton.styleFrom(
            foregroundColor: AppColors.background,
            backgroundColor: AppColors.gold,
          ),
          child: Text('Send link'),
        ),
      ],
    );
  }
}

class AuthLogoHeader extends StatefulWidget {
  const AuthLogoHeader({super.key});

  @override
  State<AuthLogoHeader> createState() => _AuthLogoHeaderState();
}

class _AuthLogoHeaderState extends State<AuthLogoHeader>
    with TickerProviderStateMixin {
  late final AnimationController _controller;
  late final AnimationController _ringController;
  late final Animation<double> _ringScale;
  late final Animation<double> _ringOpacity;
  late final Animation<double> _logoScale;
  late final Animation<double> _glowStrength;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _ringController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 1600),
    )..repeat();

    _ringScale = Tween<double>(begin: 0.82, end: 1.18).animate(
      CurvedAnimation(parent: _ringController, curve: Curves.easeOutCubic),
    );

    _ringOpacity = Tween<double>(
      begin: 0.72,
      end: 0.0,
    ).animate(CurvedAnimation(parent: _ringController, curve: Curves.easeOut));
    final pulseCurve = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    );
    _logoScale = Tween<double>(begin: 0.97, end: 1.04).animate(pulseCurve);
    _glowStrength = Tween<double>(begin: 0.22, end: 0.62).animate(pulseCurve);
  }

  @override
  void dispose() {
    _controller.dispose();
    _ringController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AnimatedBuilder(
          animation: Listenable.merge([_controller, _ringController]),
          builder: (context, child) {
            return SizedBox(
              width: 164,
              height: 164,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Transform.scale(
                    scale: _ringScale.value,
                    child: Opacity(
                      opacity: _ringOpacity.value,
                      child: Container(
                        width: 136,
                        height: 136,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(42),
                          border: Border.all(color: AppColors.gold, width: 2),
                        ),
                      ),
                    ),
                  ),
                  Transform.scale(
                    scale: _logoScale.value,
                    child: Container(
                      width: 98,
                      height: 98,
                      decoration: BoxDecoration(
                        color: AppColors.gold,
                        borderRadius: BorderRadius.circular(26),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.gold.withValues(
                              alpha: _glowStrength.value,
                            ),
                            blurRadius: 22 + (24 * _glowStrength.value),
                            spreadRadius: 2 + (6 * _glowStrength.value),
                          ),
                        ],
                      ),
                      child: Icon(
                        Icons.energy_savings_leaf,
                        color: AppColors.background,
                        size: 52,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        SizedBox(height: 4),
        Text(
          'BananaID',
          style: TextStyle(
            color: AppColors.text,
            fontSize: 38,
            fontWeight: FontWeight.w900,
          ),
        ),
        SizedBox(height: 6),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _BrandDot(),
            SizedBox(width: 9),
            Text(
              'MALAYSIAN VARIETIES',
              style: TextStyle(
                color: AppColors.mint,
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
            SizedBox(width: 9),
            _BrandDot(),
          ],
        ),
        SizedBox(height: 10),
        Text(
          'Botanical Intelligence Platform',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.muted, fontSize: 14),
        ),
      ],
    );
  }
}

class _BrandDot extends StatelessWidget {
  const _BrandDot();

  @override
  Widget build(BuildContext context) => Container(
    width: 7,
    height: 7,
    decoration: BoxDecoration(
      color: AppColors.freshGreen,
      shape: BoxShape.circle,
    ),
  );
}

class AuthInputField extends StatefulWidget {
  const AuthInputField({
    super.key,
    required this.label,
    required this.icon,
    required this.hint,
    this.controller,
    this.obscure = false,
  });

  final String label;
  final IconData icon;
  final String hint;
  final TextEditingController? controller;
  final bool obscure;

  @override
  State<AuthInputField> createState() => _AuthInputFieldState();
}

class _AuthInputFieldState extends State<AuthInputField> {
  late bool _obscureText;

  @override
  void initState() {
    super.initState();
    _obscureText = widget.obscure;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label.toUpperCase(),
          style: TextStyle(
            color: AppColors.muted,
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
        SizedBox(height: 8),
        TextField(
          controller: widget.controller,
          obscureText: _obscureText,
          keyboardType:
              widget.label.toLowerCase().contains('email')
                  ? TextInputType.emailAddress
                  : TextInputType.text,
          autocorrect: !widget.obscure,
          enableSuggestions: !widget.obscure,
          style: TextStyle(color: AppColors.text),
          decoration: InputDecoration(
            hintText: widget.hint,
            prefixIcon: Icon(widget.icon, color: AppColors.gold),
            suffixIcon:
                widget.obscure
                    ? IconButton(
                      tooltip: _obscureText ? 'Show password' : 'Hide password',
                      onPressed:
                          () => setState(() => _obscureText = !_obscureText),
                      icon: Icon(
                        _obscureText
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        color: AppColors.muted,
                      ),
                    )
                    : null,
            filled: true,
            fillColor: AppColors.cardAlt.withValues(alpha: 0.68),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: AppColors.glassBorder),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: AppColors.glassBorder),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: AppColors.gold),
            ),
          ),
        ),
      ],
    );
  }
}

class _LogoHeader extends StatelessWidget {
  const _LogoHeader();

  @override
  Widget build(BuildContext context) => AuthLogoHeader();
}

class _InputField extends StatelessWidget {
  const _InputField({
    required this.label,
    required this.icon,
    required this.hint,
    required this.controller,
    this.obscure = false,
  });

  final String label;
  final IconData icon;
  final String hint;
  final TextEditingController controller;
  final bool obscure;

  @override
  Widget build(BuildContext context) {
    return AuthInputField(
      label: label,
      icon: icon,
      hint: hint,
      controller: controller,
      obscure: obscure,
    );
  }
}

class AuthGlassPanel extends StatelessWidget {
  const AuthGlassPanel({super.key, required this.child, required this.padding});

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(24);
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.22),
            blurRadius: 24,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              color: AppColors.card.withValues(alpha: 0.78),
              borderRadius: radius,
              border: Border.all(color: AppColors.glassBorder),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
