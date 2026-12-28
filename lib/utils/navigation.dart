import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:miru_anime/layout/form_factor.dart';
import 'package:miru_anime/utils/platform.dart';

/// Opens [page] over the current one.
///
/// On iOS it can be closed with a swipe from the left side, unless it is
/// [fullscreen]: those pages use the whole screen for their own gestures.
Future<void> openPage(
  BuildContext context,
  Widget page, {
  bool fullscreen = false,
}) {
  final isPhone = FormFactor.of(context).isPhone;
  return Navigator.of(context).push<void>(switch (context.isIOS) {
    true when isPhone => CupertinoPageRoute(
      builder: (_) => page,
      fullscreenDialog: fullscreen,
    ),
    true => _FadingCupertinoRoute(
      builder: (_) => page,
      fullscreenDialog: fullscreen,
    ),
    false => PageRouteBuilder(
      pageBuilder: (_, _, _) => page,
      transitionsBuilder: _transition,
    ),
  });
}

/// The page comes up from the bottom on phones. On bigger screens it fades,
/// because the side bar has to look still.
Widget _transition(
  BuildContext context,
  Animation<double> animation,
  Animation<double> _,
  Widget child,
) {
  if (!FormFactor.of(context).isPhone) {
    return FadeTransition(opacity: animation, child: child);
  }
  return SlideTransition(
    position: animation.drive(
      Tween(
        begin: const Offset(0, 1),
        end: Offset.zero,
      ).chain(CurveTween(curve: Curves.fastOutSlowIn)),
    ),
    child: child,
  );
}

/// The page fades, because on iPad the side bar has to look still, but it
/// follows the finger that closes it. The page below never moves.
class _FadingCupertinoRoute extends CupertinoPageRoute<void> {
  _FadingCupertinoRoute({required super.builder, super.fullscreenDialog});

  /// Without it, the page below would move to the side.
  @override
  DelegatedTransitionBuilder? get delegatedTransition => null;

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final isSwiping = popGestureInProgress;
    return FadeTransition(
      opacity: isSwiping ? kAlwaysCompleteAnimation : animation,
      child: super.buildTransitions(
        context,
        isSwiping ? animation : kAlwaysCompleteAnimation,
        kAlwaysDismissedAnimation,
        child,
      ),
    );
  }
}
