import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/app_colors.dart';
import 'package:miru_anime/backend/database/app_settings.dart';

const statusBarDark = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarBrightness: Brightness.dark,
  statusBarIconBrightness: Brightness.light,
  systemNavigationBarColor: Colors.transparent,
  systemNavigationBarIconBrightness: Brightness.light,
);

/// The themes of the app. They are saved by index: don't change their order.
enum TypeTheme { purple, amoled, light }

class AppTheme extends ChangeNotifier {
  TypeTheme _type;
  AppTheme(this._type);

  TypeTheme get type => _type;

  ThemeMode get mode => switch (_type) {
    TypeTheme.amoled => ThemeMode.dark,
    TypeTheme.purple || TypeTheme.light => ThemeMode.light,
  };

  set setTheme(TypeTheme type) {
    AppSettings.saveInt(AppSettings.themeSetting, type.index);
    _type = type;
    notifyListeners();
  }
}

TextStyle _style(double size, double lineHeight, FontWeight weight) =>
    TextStyle(
      fontFamily: 'Montserrat',
      fontSize: size,
      height: lineHeight / size,
      fontWeight: weight,
      letterSpacing: 0,
    );

final _textTheme = TextTheme(
  displayLarge: _style(38, 44, FontWeight.w800),
  displayMedium: _style(33, 39, FontWeight.w800),
  displaySmall: _style(27, 32, FontWeight.w800),
  headlineSmall: _style(21, 26, FontWeight.w800),
  titleLarge: _style(18, 24, FontWeight.w600),
  titleMedium: _style(15, 20, FontWeight.w600),
  titleSmall: _style(13, 17, FontWeight.w600),
  bodyLarge: _style(15, 22, FontWeight.w500),
  bodyMedium: _style(14, 21, FontWeight.w500),
  bodySmall: _style(13, 19, FontWeight.w500),
  labelLarge: _style(14, 18, FontWeight.w600),
  labelMedium: _style(12, 16, FontWeight.w600),
  labelSmall: _style(11, 14, FontWeight.w600),
);

/// How the app uses the colors:
/// - [ColorScheme.surfaceContainer] with an [ColorScheme.outline] border for the
///   elements that can be touched;
/// - [ColorScheme.inverseSurface] for what is selected;
/// - [ColorScheme.primary] for the main action of a page;
/// - [ColorScheme.secondary] for the text that has to stand out.
final themeAppPurple = _theme(
  const ColorScheme(
    brightness: Brightness.dark,
    surface: PurpleColors.background,
    onSurface: PurpleColors.text,
    onSurfaceVariant: PurpleColors.mutedText,
    surfaceContainerLow: PurpleColors.rail,
    surfaceContainer: PurpleColors.surface,
    outline: PurpleColors.border,
    outlineVariant: PurpleColors.divider,
    primary: PurpleColors.accent,
    onPrimary: PurpleColors.background,
    secondary: PurpleColors.accentText,
    onSecondary: PurpleColors.background,
    inverseSurface: PurpleColors.text,
    onInverseSurface: PurpleColors.background,
    inversePrimary: PurpleColors.accentOnLight,
    error: Color(0xffff8a94),
    onError: PurpleColors.background,
  ),
);

final themeAppAmoled = _theme(
  const ColorScheme(
    brightness: Brightness.dark,
    surface: AmoledColors.background,
    onSurface: AmoledColors.text,
    onSurfaceVariant: AmoledColors.mutedText,
    surfaceContainerLow: AmoledColors.rail,
    surfaceContainer: AmoledColors.surface,
    outline: AmoledColors.border,
    outlineVariant: AmoledColors.divider,
    primary: AmoledColors.accent,
    onPrimary: AmoledColors.background,
    secondary: AmoledColors.accentText,
    onSecondary: AmoledColors.background,
    inverseSurface: AmoledColors.text,
    onInverseSurface: AmoledColors.background,
    inversePrimary: AmoledColors.accentOnLight,
    error: Color(0xffff8a94),
    onError: AmoledColors.background,
  ),
);

ThemeData _theme(ColorScheme colors) =>
    ThemeData.from(colorScheme: colors, textTheme: _textTheme).copyWith(
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      dividerTheme: DividerThemeData(
        color: colors.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: colors.secondary,
      ),
    );

/// Short names for what almost every widget needs.
extension ThemeContext on BuildContext {
  ColorScheme get colors => Theme.of(this).colorScheme;
  TextTheme get texts => Theme.of(this).textTheme;
}
