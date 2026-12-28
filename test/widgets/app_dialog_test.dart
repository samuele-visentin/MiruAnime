import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/widgets/dropdown_alert.dart';

void main() {
  final ios = TargetPlatformVariant.only(TargetPlatform.iOS);
  final android = TargetPlatformVariant.only(TargetPlatform.android);

  Future<void> show(
    WidgetTester tester,
    Widget dialog, {
    bool isSheet = false,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        // The theme keeps the platform of the first test that uses it.
        theme: themeAppPurple.copyWith(platform: defaultTargetPlatform),
        home: const Text('page'),
      ),
    );
    showAppDialog<void>(
      context: tester.element(find.text('page')),
      isSheet: isSheet,
      builder: (_) => dialog,
    );
    // An indicator that turns never settles.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  group('a message', () {
    late int presses;
    AppDialog confirm() => AppDialog(
      title: 'Rimuovere?',
      message: 'Non si può annullare',
      closeLabel: 'Annulla',
      options: [
        DialogOption(
          label: 'Rimuovi',
          icon: Icons.delete,
          isDestructive: true,
          onTap: () => presses++,
        ),
      ],
    );
    setUp(() => presses = 0);

    testWidgets('is an alert on iOS', (tester) async {
      await show(tester, confirm());

      expect(find.byType(CupertinoAlertDialog), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Non si può annullare'), findsOneWidget);
      final remove = tester.widget<CupertinoDialogAction>(
        find.widgetWithText(CupertinoDialogAction, 'Rimuovi'),
      );
      expect(remove.isDestructiveAction, isTrue);

      await tester.tap(find.text('Rimuovi'));
      expect(presses, 1);
      await tester.tap(find.text('Annulla'));
      await tester.pumpAndSettle();
      expect(find.byType(AppDialog), findsNothing);
      expect(presses, 1);
    }, variant: ios);

    testWidgets('has the look of the app on Android', (tester) async {
      await show(tester, confirm());

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.byType(CupertinoAlertDialog), findsNothing);
      await tester.tap(find.text('Rimuovi'));
      expect(presses, 1);
      await tester.tap(find.text('Annulla'));
      await tester.pumpAndSettle();
      expect(find.byType(AppDialog), findsNothing);
    }, variant: android);
  });

  for (final (name, variant, indicator) in [
    ('iOS', ios, CupertinoActivityIndicator),
    ('Android', android, CircularProgressIndicator),
  ]) {
    testWidgets('waits for the options on $name', (tester) async {
      await show(tester, const AppDialog(title: 'Cerco', isLoading: true));

      expect(find.byType(indicator), findsOneWidget);
    }, variant: variant);
  }

  group('a choice', () {
    late Set<int> selected;

    Future<void> choose(WidgetTester tester, {required bool singleChoice}) {
      selected = {1};
      return show(
        tester,
        isSheet: true,
        DropdownAlert(
          label: 'Numero',
          options: List.generate(40, (index) => index),
          labelOf: (option) => 'n. $option',
          selected: selected,
          singleChoice: singleChoice,
          onChanged: (value) => selected = value,
        ),
      );
    }

    testWidgets('of one option closes the sheet on iOS', (tester) async {
      await choose(tester, singleChoice: true);
      expect(find.byType(CupertinoActionSheet), findsOneWidget);
      expect(
        find.descendant(
          of: find.widgetWithText(DialogOption, 'n. 1'),
          matching: find.byIcon(Icons.check_rounded),
        ),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);

      await tester.tap(find.text('n. 2'));
      await tester.pumpAndSettle();
      expect(selected, {2});
      expect(find.byType(AppDialog), findsNothing);
      expect(find.text('page'), findsOneWidget);
    }, variant: ios);

    testWidgets('of many options keeps the sheet open on iOS', (tester) async {
      await choose(tester, singleChoice: false);
      await tester.tap(find.text('n. 2'));
      await tester.pumpAndSettle();
      expect(selected, {1, 2});
      expect(find.byIcon(Icons.check_rounded), findsNWidgets(2));

      // All the options can be reached.
      await tester.scrollUntilVisible(
        find.text('n. 39'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('n. 39'));
      await tester.pumpAndSettle();
      expect(selected, {1, 2, 39});

      await tester.tap(find.text('Chiudi'));
      await tester.pumpAndSettle();
      expect(find.byType(AppDialog), findsNothing);
    }, variant: ios);

    testWidgets('keeps the dialog open on Android', (tester) async {
      await choose(tester, singleChoice: true);
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.tap(find.text('n. 2'));
      await tester.pumpAndSettle();

      expect(selected, {2});
      expect(find.byType(AppDialog), findsOneWidget);
    }, variant: android);
  });
}
