import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/layout/form_factor.dart';
import 'package:miru_anime/navigation/side_bar.dart';
import 'package:miru_anime/widgets/app_button.dart';
import 'package:miru_anime/widgets/scroll_edge.dart';

/// A page opened above the main ones.
class AppPage extends StatelessWidget {
  final String title;
  final String? subtitle;

  /// Before the title.
  final Widget? leading;
  final WidgetBuilder builder;
  const AppPage({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    required this.builder,
  });

  @override
  Widget build(BuildContext context) => Scaffold(
    body: WithSideBar(
      child: PageLayout(
        title: title,
        subtitle: subtitle,
        leading: leading,
        showsBack: true,
        builder: builder,
      ),
    ),
  );
}

/// A title above the content of a page.
class PageLayout extends StatelessWidget {
  final String title;
  final String? subtitle;

  /// Before the title, after the button to go back.
  final Widget? leading;
  final Widget? trailing;
  final bool showsBack;

  /// Under the title, and still like it while the page scrolls.
  final Widget? header;

  /// The space of the title isn't in the padding that it sees.
  final WidgetBuilder builder;

  const PageLayout({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.showsBack = false,
    this.header,
    required this.builder,
  });

  @override
  Widget build(BuildContext context) {
    // Not built again when the bar changes.
    final content = MediaQuery.removePadding(
      context: context,
      removeTop: true,
      child: Builder(builder: builder),
    );
    return ScrolledUnder(
      builder: (context, isScrolled) {
        final color = ScrollEdge.barColor(context, isScrolled: isScrolled);
        return Column(
          children: [
            AnimatedContainer(
              duration: ScrollEdge.duration,
              color: color,
              padding: context.pagePadding.copyWith(bottom: 4),
              child: Column(
                children: [
                  Row(
                    children: [
                      if (showsBack) const PageBackButton(),
                      if (leading case final leading?)
                        Padding(
                          padding: const EdgeInsets.only(right: 14),
                          child: leading,
                        ),
                      Expanded(child: _title(context)),
                      ?trailing,
                    ],
                  ),
                  ?header,
                ],
              ),
            ),
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  content,
                  Align(
                    alignment: Alignment.topCenter,
                    child: ScrollEdge(isVisible: isScrolled, color: color),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _title(BuildContext context) {
    final texts = context.texts;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: showsBack ? texts.headlineSmall : texts.displaySmall,
          ),
        ),
        if (subtitle case final subtitle?)
          Text(
            subtitle,
            style: texts.bodySmall!.copyWith(
              color: context.colors.onSurfaceVariant,
            ),
          ),
      ],
    );
  }
}

/// Hidden on television, where the remote control already has it.
class PageBackButton extends StatelessWidget {
  final AppIconButtonStyle style;
  const PageBackButton({super.key, this.style = AppIconButtonStyle.surface});

  @override
  Widget build(BuildContext context) {
    if (FormFactor.of(context).isTv) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(right: 14),
      child: AppIconButton(
        icon: Icons.arrow_back_ios_new_rounded,
        label: 'Indietro',
        style: style,
        onTap: () => Navigator.of(context).maybePop(),
      ),
    );
  }
}
