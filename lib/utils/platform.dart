import 'package:material_ui/material_ui.dart';

extension AppPlatform on BuildContext {
  /// Whether to follow the habits of iPhone and iPad.
  bool get isIOS => Theme.of(this).platform == TargetPlatform.iOS;
}
