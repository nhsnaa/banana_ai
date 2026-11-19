// App entry point: initializes Firebase, builds the global theme, and chooses
// between the signed-out and signed-in parts of BananaID.
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'firebase_options.dart';
import 'src/models/app_user.dart';
import 'src/screens/main_shell.dart';
import 'src/screens/login_screen.dart';
import 'src/services/auth_service.dart';
import 'src/services/app_preferences_store.dart';
import 'src/theme/app_colors.dart';

Future<void> main() async {
  // Flutter plugins (including Firebase) need the engine initialized first.
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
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
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'BananaID',
      theme: ThemeData(
        useMaterial3: true,
        brightness: brightness,
        pageTransitionsTheme: PageTransitionsTheme(
          builders: {
            for (final platform in TargetPlatform.values)
              platform: const _SoftPageTransitionsBuilder(),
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
        fontFamily: 'Roboto',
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

class _SoftPageTransitionsBuilder extends PageTransitionsBuilder {
  const _SoftPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final easedAnimation = animation.drive(
      CurveTween(curve: Curves.easeInOutCubic),
    );
    final slideAnimation = Tween<Offset>(
      begin: const Offset(0.035, 0.012),
      end: Offset.zero,
    ).animate(easedAnimation);

    return FadeTransition(
      opacity: easedAnimation,
      child: SlideTransition(position: slideAnimation, child: child),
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

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<AppUser?>(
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
    );
  }
}

/*Android is doing on-device inference. The scan screen passes the selected photo to the TFLite classifier, 
then saves the result and thumbnail locally. It’s real inference on a still photo, not continuous 
classification from a live camera feed. See scan_screen.dart and banana_classifier_tflite.dart.
Web results are still a preview, not AI predictions. 

The web classifier chooses a variety from a hash of the image bytes and returns a fixed confidence. 
That’s fine for a preview, but don’t use web results to evaluate model accuracy. See banana_classifier_web.dart.
The model contract needs verification. The Android code assumes 224×224 RGB input normalized to [-1, 1] and six
outputs in a specific label order. The source code alone doesn’t confirm that the bundled model was trained with 
those exact settings, or establish its accuracy. Compare against the training pipeline and evaluate it on held-out images.

The Python backend is separate and still uses mock predictions. It returns random varieties, uses a different set
 of varieties, and preprocesses to [0, 1]. It is not the live prediction path used by the Android app; avoid relying
on it unless you later align it with the TFLite model.

Accounts are local-only, and password hashing is not production-grade. The app stores users in SQLite and uses salted SHA-256, 
which is too fast for safely storing passwords in a production authentication system. There’s also no Firebase dependency 
in the current Flutter package configuration. See auth_service.dart and pubspec.yaml.

Automated coverage is thin. The current widget test checks that the login screen loads, but there aren’t tests 
here for model label mapping, classification, or scan-history persistence. See widget_test.dart. */
