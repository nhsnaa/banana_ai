// The first thing a participant sees: a short branded intro while the app resolves
// the saved session.
//
// It exists for two reasons. It replaces the bare spinner that used to sit there
// while Firebase answered, and it gives the app a face before the login form. It is
// deliberately short (under two seconds) and never blocks the work behind it — the
// session check runs underneath, so the intro usually finishes just as the answer
// arrives.
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class AppIntro extends StatefulWidget {
  const AppIntro({
    super.key,
    required this.onFinished,
    this.duration = const Duration(milliseconds: 1700),
  });

  final VoidCallback onFinished;

  /// Shortened in tests; kept as a parameter so a future build can tune it without
  /// touching the animation itself.
  final Duration duration;

  @override
  State<AppIntro> createState() => _AppIntroState();
}

class _AppIntroState extends State<AppIntro>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );

  late final Animation<double> _logo = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.0, 0.35, curve: Curves.easeOutCubic),
  );

  late final Animation<double> _title = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.15, 0.55, curve: Curves.easeOut),
  );

  late final Animation<double> _subtitle = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.30, 0.70, curve: Curves.easeOut),
  );

  late final Animation<double> _line = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.45, 0.95, curve: Curves.easeInOut),
  );

  bool _reported = false;

  @override
  void initState() {
    super.initState();
    _controller.forward().whenComplete(_report);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Respect the system "remove animations" setting: no intro at all rather than
    // an animation someone asked not to see.
    if (MediaQuery.maybeOf(context)?.disableAnimations ?? false) {
      _controller.stop();
      WidgetsBinding.instance.addPostFrameCallback((_) => _report());
    }
  }

  void _report() {
    if (!mounted || _reported) return;
    _reported = true;
    widget.onFinished();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          // Literal values: AppColors getters are not const, and this gradient has
          // to match the native launch colour exactly so there is no visible seam.
          colors: [Color(0xFF0B1F13), Color(0xFF07140C), Color(0xFF10281A)],
        ),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FadeTransition(
              opacity: _logo,
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.82, end: 1.0).animate(_logo),
                child: Container(
                  width: 92,
                  height: 92,
                  decoration: BoxDecoration(
                    color: AppColors.gold,
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.gold.withValues(alpha: 0.28),
                        blurRadius: 34,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.energy_savings_leaf,
                    color: AppColors.background,
                    size: 46,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 22),
            FadeTransition(
              opacity: _title,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.35),
                  end: Offset.zero,
                ).animate(_title),
                child: Text(
                  'BananaID',
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 30,
                    letterSpacing: -0.6,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            FadeTransition(
              opacity: _subtitle,
              child: Text(
                'Malaysian varieties, identified on this device',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.mint,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.2,
                ),
              ),
            ),
            const SizedBox(height: 34),
            FadeTransition(
              opacity: _line,
              child: SizedBox(
                width: 96,
                child: AnimatedBuilder(
                  animation: _line,
                  builder:
                      (context, _) => ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: _line.value,
                          minHeight: 3,
                          backgroundColor: AppColors.border,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            AppColors.freshGreen,
                          ),
                        ),
                      ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
