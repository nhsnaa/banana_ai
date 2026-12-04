// App entry point: initializes Firebase, builds the global theme, and chooses
// between the signed-out and signed-in parts of BananaID.
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'firebase_options.dart';
import 'src/models/app_user.dart';
import 'src/screens/app_intro_screen.dart';
import 'src/screens/main_shell.dart';
import 'src/screens/login_screen.dart';
import 'src/services/auth_service.dart';
import 'src/services/app_preferences_store.dart';
import 'src/theme/app_colors.dart';

Future<void> main() async {
  // Flutter plugins (including Firebase) need the engine initialized first.
  WidgetsFlutterBinding.ensureInitialized();
  if (Firebase.apps.isEmpty) {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  }
  await FirebaseAppCheck.instance.activate(
    providerAndroid:
        kDebugMode
            ? const AndroidDebugProvider()
            : const AndroidPlayIntegrityProvider(),
  );
  runApp(const BananaIdApp());
}

class BananaIdApp extends StatefulWidget {
  const BananaIdApp({super.key});

  @override
  State<BananaIdApp> createState() => _BananaIdAppState();
}

class _BananaIdAppState extends State<BananaIdApp> {
  final AppPreferencesStore _preferencesStore = AppPreferencesStore();

  @override
  void initState() {
    super.initState();
    _loadTheme();
  }

  Future<void> _loadTheme() async {
    // Load the user's saved appearance before rebuilding the app theme.
    final preferences = await _preferencesStore.load();
    if (!mounted) return;
    AppColors.setLightMode(preferences.isLightMode);
    setState(() {});
  }

  void _setLightMode(bool value) {
    AppColors.setLightMode(value);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final brightness =
        AppColors.isLightMode ? Brightness.light : Brightness.dark;
    // Android's native rounded family keeps labels friendly and legible without
    // downloading a network font at runtime.
    final systemTextTheme = Typography.material2021(
      platform: defaultTargetPlatform,
    ).black.apply(
      fontFamily: 'sans-serif-rounded',
      bodyColor: AppColors.text,
      displayColor: AppColors.text,
    );
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'BananaID',
      theme: ThemeData(
        useMaterial3: true,
        brightness: brightness,
        textTheme: systemTextTheme,
        pageTransitionsTheme: const PageTransitionsTheme(
          builders: {
            // iOS-style push: the new screen slides in from the right while the
            // previous one parallaxes left. Tab switches stay instant, which is
            // both faster and what iOS itself does.
            TargetPlatform.android: CupertinoPageTransitionsBuilder(),
            TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
            TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
            TargetPlatform.windows: CupertinoPageTransitionsBuilder(),
            TargetPlatform.linux: CupertinoPageTransitionsBuilder(),
            TargetPlatform.fuchsia: CupertinoPageTransitionsBuilder(),
          },
        ),
        scaffoldBackgroundColor: AppColors.background,
        canvasColor: AppColors.background,
        cardColor: AppColors.card.withValues(alpha: 0.27),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            textStyle: TextStyle(fontWeight: FontWeight.w900),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: AppColors.cardAlt.withValues(alpha: 0.72),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 15,
          ),
          hintStyle: TextStyle(color: AppColors.muted),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: AppColors.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: AppColors.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: AppColors.gold, width: 1.5),
          ),
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: Colors.transparent,
          indicatorColor: AppColors.gold.withValues(alpha: 0.18),
          indicatorShape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          elevation: 0,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          labelTextStyle: WidgetStateProperty.all(
            TextStyle(
              color: AppColors.text,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        snackBarTheme: SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.cardAlt,
          contentTextStyle: TextStyle(
            color: AppColors.text,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
          actionTextColor: AppColors.gold,
          closeIconColor: AppColors.text,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.gold,
          brightness: brightness,
          primary: AppColors.gold,
          secondary: AppColors.freshGreen,
          surface: AppColors.card,
        ),
      ),
      builder: (context, child) {
        final mediaQuery = MediaQuery.of(context);

        return MediaQuery(
          data: mediaQuery.copyWith(textScaler: TextScaler.noScaling),
          child: child!,
        );
      },
      home: _AuthenticationGate(onThemeChanged: _setLightMode),
    );
  }
}

class _AuthenticationGate extends StatefulWidget {
  const _AuthenticationGate({required this.onThemeChanged});

  final ValueChanged<bool> onThemeChanged;

  @override
  State<_AuthenticationGate> createState() => _AuthenticationGateState();
}

class _AuthenticationGateState extends State<_AuthenticationGate> {
  final AuthService _authService = AuthService();
  late final Future<AppUser?> _userFuture = _authService.currentUser();
  bool _introFinished = false;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // The session lookup runs under the intro, so the two seconds are spent
        // looking at the brand instead of at a bare spinner.
        FutureBuilder<AppUser?>(
          future: _userFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return Scaffold(body: Center(child: CircularProgressIndicator()));
            }
            final user = snapshot.data;
            return user == null
                ? LoginScreen(onThemeChanged: widget.onThemeChanged)
                : MainShell(
                  currentUser: user,
                  onThemeChanged: widget.onThemeChanged,
                );
          },
        ),
        if (!_introFinished)
          Positioned.fill(
            child: AppIntro(
              onFinished: () {
                if (!mounted) return;
                setState(() => _introFinished = true);
              },
            ),
          ),
      ],
    );
  }
}
// flutter run --release --dart-define-from-file=.env.local.json