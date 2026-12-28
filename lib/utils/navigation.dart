import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/layout/form_factor.dart';

Future<void> openPage(BuildContext context, Widget page) =>
    Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (_, _, _) => page,
        transitionsBuilder: _transition,
      ),
    );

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
