import 'package:material_ui/material_ui.dart';

@pragma('vm:prefer-inline')
AnimatedWidget transitionBuilder(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child
) {
    const begin = Offset(0.0, 1.0);
    const end = Offset.zero;
    const curve = Curves.fastOutSlowIn;
    final tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));

    return SlideTransition(
        position: animation.drive(tween),
        child: child,
    );
}