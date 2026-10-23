import 'package:flutter/material.dart';

import 'src/models/app_user.dart';
import 'src/screens/main_shell.dart';
import 'src/screens/login_screen.dart';
import 'src/services/auth_service.dart';
import 'src/theme/app_colors.dart';

void main() {
  runApp(const BananaIdApp());
}

class BananaIdApp extends StatelessWidget {
  const BananaIdApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'BananaID',
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: AppColors.background,
        canvasColor: AppColors.background,
        cardColor: AppColors.card.withValues(alpha: 0.27),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            textStyle: const TextStyle(fontWeight: FontWeight.w900),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: Colors.transparent,
          indicatorColor: AppColors.gold.withValues(alpha: 0.18),
          labelTextStyle: WidgetStateProperty.all(
            const TextStyle(
              color: AppColors.text,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        snackBarTheme: SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.cardAlt,
          contentTextStyle: const TextStyle(
            color: AppColors.text,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
          actionTextColor: AppColors.gold,
          closeIconColor: AppColors.text,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.gold,
          brightness: Brightness.dark,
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
      home: const _AuthenticationGate(),
    );
  }
}

class _AuthenticationGate extends StatefulWidget {
  const _AuthenticationGate();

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
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final user = snapshot.data;
        return user == null ? const LoginScreen() : MainShell(currentUser: user);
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
