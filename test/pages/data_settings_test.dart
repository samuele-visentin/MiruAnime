import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/backend/database/app_data.dart';
import 'package:miru_anime/navigation/app_tab.dart';
import 'package:miru_anime/pages/settings_page/data_settings.dart';
import 'package:provider/provider.dart';

import '../support/app.dart';

class _Data extends Fake implements AppData {
  final calls = <String>[];
  var fails = false;

  /// Null if it can't be read.
  int? size = 0;

  @override
  Future<int> cacheSize() async => size ?? (throw Exception());

  @override
  Future<void> clearTemporary() async {
    calls.add('temporary');
    size = 0;
  }

  @override
  Future<void> clearAll() async {
    if (fails) throw Exception();
    calls.add('all');
  }
}

void main() {
  late _Data data;
  late int resets;

  late CurrentTab tab;

  Future<void> show(
    WidgetTester tester, [
    Size size = phone,
    int? cache = 0,
  ]) async {
    data = _Data()..size = cache;
    tab = CurrentTab();
    addTearDown(tab.dispose);
    resets = 0;
    tester.useScreen(size);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('PonnamKarthik/fluttertoast'),
      (_) async => true,
    );
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: tab,
        child: MaterialApp(
          theme: themeAppPurple,
          home: Scaffold(
            body: SingleChildScrollView(
              child: DataSettings(data: data, onReset: () => resets++),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
    // The package of the messages keeps a timer.
    await tester.pump(const Duration(seconds: 10));
  }

  testWidgets('the cache is cleared at once', (tester) async {
    await show(tester);
    await tap(tester, 'Svuota cache');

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

  testWidgets('says how much space the cache takes, until it is cleared', (
    tester,
  ) async {
    await show(tester, phone, 35861299);
    expect(find.text('34,2 MB'), findsOneWidget);

    await tap(tester, 'Svuota cache');
    expect(find.text('0 MB'), findsOneWidget);
  });

  testWidgets('the space is counted again when the page is opened', (
    tester,
  ) async {
    await show(tester, phone, 300 * 1024 * 1024);
    expect(find.text('300 MB'), findsOneWidget);

    data.size = 20;
    tab.value = AppTab.settings;
    await tester.pumpAndSettle();
    expect(find.text('meno di 0,1 MB'), findsOneWidget);
  });

  testWidgets('without the space there is still the button', (tester) async {
    await show(tester, phone, null);
    expect(find.textContaining('MB'), findsNothing);
    expect(find.text('Calcolo…'), findsNothing);
    await tap(tester, 'Svuota cache');
    expect(data.calls, ['temporary']);
  });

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
