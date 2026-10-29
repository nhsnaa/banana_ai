// Central palette and theme-mode values used throughout the interface.
import 'package:flutter/material.dart';

class AppColors {
  const AppColors._();

  static bool _isLightMode = false;

  static bool get isLightMode => _isLightMode;

  static void setLightMode(bool value) => _isLightMode = value;

  static Color get background =>
      _isLightMode ? const Color(0xFFFAF9F2) : const Color(0xFF07140C);
  static Color get card =>
      _isLightMode ? const Color(0xFFFFFEFA) : const Color(0xFF122D18);
  static Color get cardAlt =>
      _isLightMode ? const Color(0xFFF1F1E3) : const Color(0xFF183B21);
  static Color get border =>
      _isLightMode ? const Color(0xFFD4DDC9) : const Color(0xFF295431);
  static Color get glass =>
      _isLightMode ? const Color(0xCCFFFFFF) : const Color(0x66FFFFFF);
  static Color get glassBorder =>
      _isLightMode ? const Color(0x553D6A43) : const Color(0x33FFFFFF);
  static const goldAccent = Color(0xFFFFC533);
  static const goldDarkAccent = Color(0xFFE5A60D);
  static const greenAccent = Color(0xFF38E07A);
  static const mintAccent = Color(0xFF8EF5B0);
  static const blueAccent = Color(0xFF69A7FF);
  static const purpleAccent = Color(0xFFC084FC);
  static Color get gold => _isLightMode ? const Color(0xFF956000) : goldAccent;
  static Color get goldDark =>
      _isLightMode ? const Color(0xFF754900) : goldDarkAccent;
  static Color get freshGreen =>
      _isLightMode ? const Color(0xFF187341) : greenAccent;
  static Color get mint => _isLightMode ? const Color(0xFF286D45) : mintAccent;
  static Color get text =>
      _isLightMode ? const Color(0xFF17251A) : const Color(0xFFF6F8EF);
  static Color get muted =>
      _isLightMode ? const Color(0xFF5C6D5E) : const Color(0xFFA7B5A5);
  static const danger = Color(0xFFFF6B5D);
  static Color get blue => _isLightMode ? const Color(0xFF245FA8) : blueAccent;
  static Color get purple =>
      _isLightMode ? const Color(0xFF743C9E) : purpleAccent;
}
