import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:davebarzz/config/colors.dart';
import 'package:google_fonts/google_fonts.dart';

ThemeData lightTheme = ThemeData(
  brightness: Brightness.light,
  scaffoldBackgroundColor: appLightBackground,
  colorScheme: ColorScheme.light(
    surface: appLightBackground,
    onSurface: appLightTextPrimary,
    secondary: appLightSecondary,
    onSecondary: appLightTextSecondary,
    secondaryContainer: appLightCardBG,
    primaryContainer: appLightOtpBg,
    outline: appLightBorder
  ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: appLightSecondary
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) => appLightBackground),
      thumbIcon: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return Icon(Icons.dark_mode);
        }
        return Icon(Icons.light_mode_outlined, color: Color(0XFF475569),);
      }),
      trackColor: WidgetStateProperty.resolveWith((states) => Color(0XFF475569)),
      trackOutlineColor: WidgetStateProperty.resolveWith((states) =>  Color(0XFF475569)),
    ),
    textTheme: TextTheme(
      headlineLarge: GoogleFonts.inter(color: appLightTextPrimary, fontWeight: FontWeight.w700, fontSize: 24),
      headlineMedium: GoogleFonts.inter(color: appLightTextPrimary, fontWeight: FontWeight.w700, fontSize: 18),
      labelLarge: GoogleFonts.inter(color: appLightTextSecondary, fontWeight: FontWeight.w600, fontSize: 16),
      labelMedium: GoogleFonts.inter(color: appLightTextSecondary, fontWeight: FontWeight.w600, fontSize: 14),
      bodyLarge: GoogleFonts.inter(color: appLightTextPrimary, fontWeight: FontWeight.w500, fontSize: 16),
      bodyMedium: GoogleFonts.inter(color: appLightTextSecondary, fontWeight: FontWeight.w500, fontSize: 14),
      bodySmall: GoogleFonts.inter(color: appLightTextSecondary, fontWeight: FontWeight.w400, fontSize: 12),
      displayMedium: GoogleFonts.inter(color: appLightSecondary, fontWeight: FontWeight.w500, fontSize: 14),
      displaySmall: GoogleFonts.inter(color: appLightTextPrimary, fontWeight: FontWeight.w400, fontSize: 12),
    ),
    iconTheme: IconThemeData(
      color: Colors.grey.shade500
    ),
    iconButtonTheme: IconButtonThemeData(
      style: ButtonStyle(
        iconColor: WidgetStateProperty.all<Color>(appDarkTextSecondary),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: Size(double.infinity, 48),
          foregroundColor: Colors.white,
          textStyle: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 16),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10)
          ),
          backgroundColor: WidgetStateColor.resolveWith((state) => Colors.transparent),
        )
    ),
    inputDecorationTheme: InputDecorationTheme(
      iconColor: Colors.grey,
      suffixIconColor: Colors.grey,
      prefixIconColor: Colors.grey,
      hintStyle: TextStyle(color: Colors.grey),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: appLightBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: appLightBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: appLightBorder),
      ),
    ),
    checkboxTheme: CheckboxThemeData(
      checkColor: WidgetStateProperty.all<Color>(appLightTextSecondary),
      fillColor: WidgetStateColor.resolveWith((states) {
        return Colors.transparent;
      }),
      side: WidgetStateBorderSide.resolveWith((states) {
        return BorderSide.none;
      }),
    ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      padding: EdgeInsets.symmetric(vertical: 10),
      side: BorderSide(color: appLightTextSecondary),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12)
      )
    )
  ),
  bottomNavigationBarTheme: BottomNavigationBarThemeData(
    backgroundColor: appLightBottomNavBg,
  ),
  datePickerTheme: DatePickerThemeData(
    todayBorder: BorderSide(
        color: appLightSecondary,
    ),
    todayBackgroundColor: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.selected)) {
        return appLightSecondary.withAlpha(150);
      }
    }),
    todayForegroundColor: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.selected)) {
        return Colors.white;
      }
      return appLightSecondary;
    }),
    yearBackgroundColor: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.selected)) {
        return appLightSecondary;
      }
      return Colors.transparent;
    }),
    dayBackgroundColor: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.selected)) {
        return appLightSecondary;
      }
      return Colors.transparent;
    }),
    dayForegroundColor: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.selected)) {
        return Colors.white;
      }
      return appLightTextSecondary;
    }),
    cancelButtonStyle: TextButton.styleFrom(
      foregroundColor: appLightSecondary,
    ),
    confirmButtonStyle: TextButton.styleFrom(
      foregroundColor: appLightTextPrimary,
    ),
  ),
);


//------DARK------//
ThemeData darkTheme = ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: appDarkBackground,
    colorScheme: ColorScheme.dark(
      surface: appDarkBackground,
      onSurface: appDarkTextPrimary,
      secondary: appDarkSecondary,
      onSecondary: appDarkTextSecondary,
      secondaryContainer: appDarkCardBG,
      primaryContainer: appDarkOtpBg,
      outline: appDarkBorder
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: appDarkSecondary
      )
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
        color: appLightSecondary
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) => appDarkTextPrimary),
        thumbIcon: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return Icon(Icons.dark_mode, color: gradientBlue,);
          }
          return Icon(Icons.light_mode_outlined);
        }),
      trackColor: WidgetStateProperty.resolveWith((states) => gradientBlue),
      // trackOutlineColor: WidgetStateProperty.resolveWith((states) => appDarkTextPrimary),
    ),
    textTheme: TextTheme(
      headlineLarge: GoogleFonts.inter(color: appDarkTextPrimary, fontWeight: FontWeight.w700, fontSize: 22),
      headlineMedium: GoogleFonts.inter(color: appDarkTextPrimary, fontWeight: FontWeight.w700, fontSize: 18),
      labelLarge: GoogleFonts.inter(color: appDarkTextSecondary, fontWeight: FontWeight.w600, fontSize: 16),
      labelMedium: GoogleFonts.inter(color: appDarkTextSecondary, fontWeight: FontWeight.w600, fontSize: 14),
      bodyLarge: GoogleFonts.inter(color: appDarkTextSecondary, fontWeight: FontWeight.w500, fontSize: 16),
      bodyMedium: GoogleFonts.inter(color: appDarkTextSecondary, fontWeight: FontWeight.w500, fontSize: 14),
      bodySmall: GoogleFonts.inter(color: appDarkTextSecondary, fontWeight: FontWeight.w400, fontSize: 12),
      displayMedium: GoogleFonts.inter(color: appDarkSecondary, fontWeight: FontWeight.w500, fontSize: 14),
      displaySmall: GoogleFonts.inter(color: appDarkSecondary, fontWeight: FontWeight.w400, fontSize: 12),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: ButtonStyle(
        iconColor: WidgetStateProperty.all<Color>(appDarkTextSecondary),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
            minimumSize: Size(double.infinity, 48),
            foregroundColor: Colors.white,
            textStyle: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10)
            ),
            backgroundColor: WidgetStateColor.resolveWith((state) => Colors.transparent),
        )
    ),
  inputDecorationTheme: InputDecorationTheme(
    prefixIconColor: appDarkTextSecondary,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: appDarkBorder),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: appDarkBorder),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: appDarkBorder),
    ),
  ),
  checkboxTheme: CheckboxThemeData(
    checkColor: WidgetStateProperty.all<Color>(appDarkTextSecondary),
      fillColor: WidgetStateColor.resolveWith((states) {
        return Colors.transparent;
      }),
    side: WidgetStateBorderSide.resolveWith((states) {
      return BorderSide.none;
    }),
  ),
    outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
            padding: EdgeInsets.symmetric(vertical: 10),
            side: BorderSide(color: appDarkTextSecondary),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12.r)
            )
        )
    ),
  bottomNavigationBarTheme: BottomNavigationBarThemeData(
    backgroundColor: appDarkBottomNavBg
  ),
    datePickerTheme: DatePickerThemeData(
      todayBorder: BorderSide(
          color: appDarkSecondary,
      ),
      todayBackgroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return appDarkSecondary.withAlpha(150);
        }
      }),
      todayForegroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return Colors.black87;
        }
        return appDarkSecondary;
      }),
      yearBackgroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return appDarkSecondary;
        }
        return Colors.transparent;
      }),
      dayBackgroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return appDarkSecondary;
        }
        return Colors.transparent;
      }),
      dayForegroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return Colors.black87;
        }
        return appDarkTextSecondary;
      }),
      cancelButtonStyle: TextButton.styleFrom(
        foregroundColor: appDarkSecondary,
      ),
      confirmButtonStyle: TextButton.styleFrom(
        foregroundColor: appDarkTextPrimary,
      ),
    )
);