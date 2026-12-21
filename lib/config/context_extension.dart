import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../main.dart';

extension ContextExtension on BuildContext {
  bool get isDarkMode {
    // final brightness = MediaQuery.of(this).platformBrightness;
    // return brightness == Brightness.dark;
    return themeManager.themeMode == ThemeMode.dark;
  }

  double get deviceScreenWidth => MediaQuery.of(this).size.width;
  double get deviceScreenHeight => MediaQuery.of(this).size.height;
  Orientation get deviceScreenOrientation => MediaQuery.of(this).orientation;
  bool get isKeyboardClosed => MediaQuery.of(this).viewInsets.bottom == 0;

  ThemeData get themeData => Theme.of(this);
  TextTheme get textTheme => Theme.of(this).textTheme;
  ColorScheme get colorScheme => Theme.of(this).colorScheme;

  TextStyle get headlineLarge =>
      Theme.of(this).textTheme.headlineLarge!.copyWith(
        fontSize: 24.sp,
      );

  TextStyle get headlineMedium =>
      Theme.of(this).textTheme.headlineMedium!.copyWith(
        fontSize: 18.sp,
      );

  TextStyle get labelLarge =>
      Theme.of(this).textTheme.labelLarge!.copyWith(
        fontSize: 16.sp,
      );

  TextStyle get labelMedium =>
      Theme.of(this).textTheme.labelMedium!.copyWith(
        fontSize: 14.sp,
      );

  TextStyle get bodyLarge =>
      Theme.of(this).textTheme.bodyLarge!.copyWith(
        fontSize: 16.sp,
      );

  TextStyle get bodyMedium =>
      Theme.of(this).textTheme.bodyMedium!.copyWith(
        fontSize: 14.sp,
      );

  TextStyle get bodySmall =>
      Theme.of(this).textTheme.bodySmall!.copyWith(
        fontSize: 12.sp,
      );

  TextStyle get displayMedium =>
      Theme.of(this).textTheme.displayMedium!.copyWith(
        fontSize: 14.sp,
      );

  TextStyle get displaySmall =>
      Theme.of(this).textTheme.displaySmall!.copyWith(
        fontSize: 12.sp,
      );

  void screenPop() => Navigator.of(this).pop();

  void screenPush(Widget widget) => Navigator.of(this).push(MaterialPageRoute(
    builder: (ctx) => widget,),
  );
}