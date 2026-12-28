import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/utils/platform.dart';

/// The background of the elements that float over the page.
///
/// It is translucent on iOS, like the bars of the system, and solid elsewhere.
/// The glass is dark enough to read a white text also over a white image.
class Glass extends StatelessWidget {
  static const opacity = 0.78;
  static const _blur = 22.0;

  final BorderRadius borderRadius;
  final Widget child;
  const Glass({super.key, required this.borderRadius, required this.child});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isTranslucent = context.isIOS;
    final content = DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow.withValues(
          alpha: isTranslucent ? opacity : 1,
        ),
        borderRadius: borderRadius,
        border: Border.all(
          color: isTranslucent
              ? Colors.white.withValues(alpha: 0.34)
              : colors.outline,
        ),
      ),
      child: child,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: const [
          BoxShadow(
            color: Color(0x73000000),
            blurRadius: 22,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: isTranslucent
          ? ClipRRect(
              borderRadius: borderRadius,
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: _blur, sigmaY: _blur),
                child: content,
              ),
            )
          : content,
    );
  }
}
