// The first thing a participant sees: an editorial title card while the app resolves
// the saved session.
//
// Photo-led and bottom-left: a blurred banana fills the frame as texture, scrimmed top
// and bottom so the words never land on a bright spot, with the wordmark sitting like a
// magazine cover line. No gold, no progress bar — a bar on a screen that lasts a second
// draws attention to the waiting instead of the brand.
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class AppIntro extends StatefulWidget {
  const AppIntro({
    super.key,
    required this.onFinished,
    this.duration = const Duration(milliseconds: 1200),
  });

  final VoidCallback onFinished;

  /// Shortened further in tests; kept as a parameter so the timing can be tuned
  /// without touching the animation itself.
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

  // The photograph fades up and pushes in slowly: enough that the screen feels alive
  // for its 1.2 s, small enough that nobody notices it moving.
  late final Animation<double> _backdrop = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.0, 0.45, curve: Curves.easeOut),
  );

  late final Animation<double> _kicker = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.05, 0.50, curve: Curves.easeOut),
  );

  late final Animation<double> _title = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.15, 0.65, curve: Curves.easeOut),
  );

  late final Animation<double> _subtitle = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.35, 0.80, curve: Curves.easeOut),
  );

  late final Animation<double> _rule = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.50, 0.95, curve: Curves.easeInOut),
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
    // Respect the system "remove animations" setting: show nothing at all rather
    // than an animation someone asked not to see.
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
    // The Material wrapper is not decoration. Text rendered without a Material
    // ancestor gets Flutter's fallback text theme, which underlines every glyph in
    // yellow (material/app.dart, _kFallbackTextTheme). This screen is mounted in a
    // Stack at the root, so there is no Scaffold above it to supply one.
    return Material(
      type: MaterialType.transparency,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // A blurred, dimmed photograph of Pisang Mas, generated at 70 KB from the
          // app's own asset by tools/make_intro_backdrop.py. Blurred on purpose: a
          // sharp subject competes with the title, a soft one reads as texture.
          FadeTransition(
            opacity: _backdrop,
            child: ScaleTransition(
              scale: Tween<double>(begin: 1.0, end: 1.06).animate(_backdrop),
              child: Image.asset(
                'assets/brand/intro_backdrop.jpg',
                fit: BoxFit.cover,
              ),
            ),
          ),
          // Scrim: light at the top where the fruit shows, heavy at the bottom where
          // the words sit.
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  const Color(0xFF07140C).withValues(alpha: 0.55),
                  const Color(0xFF07140C).withValues(alpha: 0.20),
                  const Color(0xFF07140C).withValues(alpha: 0.96),
                ],
                stops: const [0.0, 0.38, 1.0],
              ),
            ),
          ),
          Positioned(
            left: 22,
            right: 22,
            bottom: 34,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                FadeTransition(
                  opacity: _kicker,
                  child: Text(
                    'MALAYSIAN VARIETIES',
                    style: TextStyle(
                      color: AppColors.mint,
                      fontSize: 9.5,
                      letterSpacing: 2.2,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                FadeTransition(
                  opacity: _title,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 0.12),
                      end: Offset.zero,
                    ).animate(_title),
                    child: Text(
                      'BananaID',
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 34,
                        letterSpacing: -0.6,
                        height: 1.05,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                FadeTransition(
                  opacity: _subtitle,
                  child: Text(
                    'Identified on this device',
                    style: TextStyle(
                      color: AppColors.text.withValues(alpha: 0.86),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                // Mint, not gold: a short accent rule is part of the editorial look,
                // but gold reads as the yellow line this design exists to avoid.
                FadeTransition(
                  opacity: _rule,
                  child: SizedBox(
                    width: 26 * _rule.value,
                    child: Container(height: 2, color: AppColors.mint),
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
