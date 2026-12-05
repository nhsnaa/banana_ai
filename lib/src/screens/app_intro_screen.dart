// The first thing a participant sees: a short branded intro while the app resolves
// the saved session.
//
// Plain on purpose: the wordmark and one line of subtitle on flat dark green. No
// photograph, no gradient, no rule, no progress bar. The wait it covers is the Firebase
// session lookup, which already exists, so opening is no slower than before.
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

  late final Animation<double> _title = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.0, 0.60, curve: Curves.easeOut),
  );

  late final Animation<double> _subtitle = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.30, 0.90, curve: Curves.easeOut),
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
      child: ColoredBox(
        // Flat, and exactly the Android launch window colour, so the handover from
        // the system splash has no visible edge.
        color: const Color(0xFF07140C),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FadeTransition(
                opacity: _title,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 0.08),
                    end: Offset.zero,
                  ).animate(_title),
                  child: Text(
                    'BananaID',
                    style: TextStyle(
                      color: AppColors.text,
                      fontSize: 34,
                      letterSpacing: -0.4,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
              FadeTransition(
                opacity: _subtitle,
                child: Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    'Malaysian varieties',
                    style: TextStyle(
                      color: AppColors.mint,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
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
