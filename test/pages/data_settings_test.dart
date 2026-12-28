import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/backend/database/app_data.dart';
import 'package:miru_anime/pages/settings_page/data_settings.dart';

import '../support/app.dart';

class _Data extends Fake implements AppData {
  final calls = <String>[];
  var fails = false;

  @override
  Future<void> clearTemporary() async => calls.add('temporary');

  @override
  Future<void> clearAll() async {
    if (fails) throw Exception();
    calls.add('all');
  }
}

void main() {
  late _Data data;
  late int resets;

  Future<void> show(WidgetTester tester, [Size size = phone]) {
    data = _Data();
    resets = 0;
    tester.useScreen(size);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('PonnamKarthik/fluttertoast'),
      (_) async => true,
    );
    return tester.pumpWidget(
      MaterialApp(
        theme: themeAppPurple,
        home: Scaffold(
          body: DataSettings(data: data, onReset: () => resets++),
        ),
      ),
    );
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
    // The package of the messages keeps a timer.
    await tester.pump(const Duration(seconds: 10));
  }

  testWidgets('the cache is cleared at once', (tester) async {
    await show(tester);
    await tap(tester, 'Cancella cache temporanea');

    expect(data.calls, ['temporary']);
    expect(resets, 0);
  });

  for (final size in [phone, tablet, television]) {
    testWidgets('everything is removed only after a confirmation on $size', (
      tester,
    ) async {
      await show(tester, size);
      await tap(tester, 'Rimuovi tutto');
      expect(find.textContaining('Non si può annullare'), findsOneWidget);
      expect(data.calls, isEmpty);

      await tap(tester, 'Annulla');
      expect(data.calls, isEmpty);

      await tap(tester, 'Rimuovi tutto');
      await tester.ensureVisible(find.text('Sì, rimuovi tutto'));
      await tap(tester, 'Sì, rimuovi tutto');
      expect(data.calls, ['all']);
      expect(resets, 1);
    });
  }

  testWidgets('with a remote control, confirming twice removes nothing', (
    tester,
  ) async {
    await show(tester, television);
    await tap(tester, 'Rimuovi tutto');
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    await tester.pumpAndSettle();

    expect(find.text('Rimuovere tutto?'), findsNothing);
    expect(data.calls, isEmpty);
  });

  testWidgets('the options stay as they are if it fails', (tester) async {
    await show(tester);
    data.fails = true;
    await tap(tester, 'Rimuovi tutto');
    await tap(tester, 'Sì, rimuovi tutto');

    expect(resets, 0);
  });
}
