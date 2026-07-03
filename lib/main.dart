import 'package:flutter/material.dart';

import 'src/screens/login_screen.dart';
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
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: AppColors.card.withValues(alpha: 0.30),
          indicatorColor: AppColors.gold.withValues(alpha: 0.22),
          labelTextStyle: WidgetStateProperty.all(
            const TextStyle(color: AppColors.text, fontWeight: FontWeight.w700),
          ),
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
      home: const LoginScreen(),
    );
  }
}
