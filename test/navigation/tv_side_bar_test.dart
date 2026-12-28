import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/navigation/app_tab.dart';
import 'package:miru_anime/navigation/side_bar.dart';
import 'package:miru_anime/widgets/pressable.dart';
import 'package:provider/provider.dart';

import '../support/app.dart';

void main() {
  testWidgets('going back to the home leaves the focus on the bar', (
    tester,
  ) async {
    tester.useScreen(television);
    final current = CurrentTab()..value = AppTab.explore;
    addTearDown(current.dispose);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: current,
        child: MaterialApp(
          theme: themeAppPurple,
          home: Scaffold(
            body: WithSideBar(
              child: ListenableBuilder(
                listenable: current,
                builder: (_, _) => ExcludeFocus(
                  excluding: current.value != AppTab.explore,
                  child: Center(
                    child: Pressable.outlined(
                      onTap: () {},
                      autofocus: true,
                      radius: 8,
                      child: const Text('In Esplora'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    // The focus is shown after a key.
    await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsNothing);

    // As the button to go back does.
    current.value = AppTab.home;
    await tester.pumpAndSettle();

    final ring = find.byKey(const ValueKey('focusRing'));
    expect(
      find.descendant(
        of: find.ancestor(of: ring, matching: find.byType(Pressable)),
        matching: find.text('Home'),
      ),
      findsOneWidget,
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    await tester.pumpAndSettle();
    expect(current.value, AppTab.explore);
  });
}
