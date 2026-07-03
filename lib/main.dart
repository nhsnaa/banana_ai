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
