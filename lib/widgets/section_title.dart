import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/layout/form_factor.dart';

/// The title of a part of a page.
class SectionTitle extends StatelessWidget {
  final String text;

  /// Shown on the other side.
  final Widget? trailing;

  /// Whether it is close to what comes before and after, for the pages with many
  /// rows.
  final bool isDense;
  const SectionTitle(
    this.text, {
    super.key,
    this.trailing,
    this.isDense = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: context.sidePadding.copyWith(
        top: isDense ? 10 : 20,
        bottom: isDense ? 2 : 6,
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                text,
                style: context.texts.titleLarge!.copyWith(
                  color: context.colors.secondary,
                ),
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}
