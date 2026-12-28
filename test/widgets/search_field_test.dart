import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/widgets/pressable.dart';
import 'package:miru_anime/widgets/search_field.dart';

import '../support/app.dart';

void main() {
  testWidgets('on television one press goes from the title to the results', (
    tester,
  ) async {
    tester.useScreen(television);
    final text = TextEditingController();
    addTearDown(text.dispose);
    final submitted = <String>[];
    final opened = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: themeAppPurple,
        home: Scaffold(
          body: Column(
            children: [
              SearchField(
                controller: text,
                onChanged: (_) {},
                onSubmitted: submitted.add,
                autofocus: true,
              ),
              Pressable.outlined(
                onTap: () => opened.add('result'),
                radius: 8,
                child: const Text('result'),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'spirit');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    expect(submitted, ['spirit']);
    expect(tester.testTextInput.isVisible, isFalse);
    expect(find.byKey(const ValueKey('focusRing')), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    expect(opened, ['result']);
  });
}
