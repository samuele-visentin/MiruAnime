import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/widgets/glass.dart';
import 'package:miru_anime/widgets/pressable.dart';

enum AppButtonStyle {
  /// The main action of the page.
  primary,
  normal,

  /// An action that has to stand out from the normal ones.
  light,
}

/// A button with a text and an optional icon.
class AppButton extends StatelessWidget {
  static const height = 48.0;
  static const _radius = 14.0;

  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final AppButtonStyle style;
  final bool autofocus;

  /// Whether the text starts from the left instead of being in the center.
  final bool alignStart;

  /// Shown instead of [icon].
  final Widget? leading;

  const AppButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.leading,
    this.style = AppButtonStyle.normal,
    this.autofocus = false,
    this.alignStart = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final (background, foreground, iconColor) = switch (style) {
      AppButtonStyle.primary => (
        colors.primary,
        colors.onPrimary,
        colors.onPrimary,
      ),
      AppButtonStyle.normal => (
        colors.surfaceContainer,
        colors.onSurface,
        colors.secondary,
      ),
      AppButtonStyle.light => (
        colors.inverseSurface,
        colors.onInverseSurface,
        colors.inversePrimary,
      ),
    };
    return Pressable.outlined(
      onTap: onTap,
      autofocus: autofocus,
      radius: _radius,
      pressColor: foreground,
      child: Container(
        constraints: const BoxConstraints(minHeight: height),
        padding: EdgeInsets.symmetric(
          horizontal: alignStart ? 12 : 16,
          vertical: 8,
        ),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(_radius),
          border: style == AppButtonStyle.normal
              ? Border.all(color: colors.outline)
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: alignStart
              ? MainAxisAlignment.start
              : MainAxisAlignment.center,
          children: [
            if (leading ?? _icon(iconColor) case final leading?) ...[
              leading,
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Text(
                label,
                style: context.texts.labelLarge!.copyWith(color: foreground),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget? _icon(Color color) =>
      icon == null ? null : Icon(icon, size: 20, color: color);
}

/// A button with only an icon.
class AppIconButton extends StatelessWidget {
  static const size = 44.0;

  final IconData icon;

  /// Read by the screen readers.
  final String label;
  final VoidCallback? onTap;
  final AppIconButtonStyle style;
  final Color? color;

  const AppIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.style = AppIconButtonStyle.surface,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final radius = BorderRadius.circular(size / 2);
    final child = SizedBox.square(
      dimension: size,
      child: Icon(icon, size: 21, color: color ?? colors.onSurface),
    );
    return Pressable.outlined(
      onTap: onTap,
      semanticLabel: label,
      radius: size / 2,
      child: switch (style) {
        AppIconButtonStyle.glass => Glass(borderRadius: radius, child: child),
        AppIconButtonStyle.plain => child,
        AppIconButtonStyle.surface => DecoratedBox(
          decoration: BoxDecoration(
            color: colors.surfaceContainer,
            borderRadius: radius,
            border: Border.all(color: colors.outline),
          ),
          child: child,
        ),
      },
    );
  }
}

enum AppIconButtonStyle {
  surface,

  /// For the buttons over an image.
  glass,

  /// Without a background.
  plain,
}
