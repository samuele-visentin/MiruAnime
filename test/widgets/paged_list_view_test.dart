import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/logic/paged_list.dart';
import 'package:miru_anime/widgets/default_error_page.dart';
import 'package:miru_anime/widgets/dropdown_alert.dart';
import 'package:miru_anime/widgets/paged_list_view.dart';

void main() {
  Widget app(PagedList<int> list, ScrollController controller) => MaterialApp(
    home: Scaffold(
      body: PagedListView(
        list: list,
        controller: controller,
        loading: const Text('loading'),
        header: (page) => Text('page $page'),
        builder: (items) => ListView(
          controller: controller,
          children: [
            for (final item in items)
              SizedBox(height: 100, child: Text('item $item')),
          ],
        ),
      ),
    ),
  );

  testWidgets('loads the next page near the end', (tester) async {
    final controller = ScrollController();
    final list = PagedList<int>(
      (page) async =>
          (items: List.generate(20, (i) => page * 100 + i), maxPage: 3),
    );
    await tester.pumpWidget(app(list, controller));
    expect(find.text('loading'), findsOneWidget);
    list.refresh();

    await tester.pumpAndSettle();
    expect(find.text('page 1'), findsOneWidget);
    expect(find.text('item 100'), findsOneWidget);

    controller.jumpTo(controller.position.maxScrollExtent);
    await tester.pumpAndSettle();
    expect(find.text('page 2'), findsOneWidget);
    expect(list.items, hasLength(40));
  });

  testWidgets('fills the screen if a page is too short', (tester) async {
    final list = PagedList<int>((page) async => (items: [page], maxPage: 3));
    await tester.pumpWidget(app(list, ScrollController()));
    list.refresh();
    await tester.pumpAndSettle();

    expect(find.text('page 3'), findsOneWidget);
  });

  testWidgets('an error on another page can be retried', (tester) async {
    var offline = true;
    final list = PagedList<int>((page) async {
      if (page > 1 && offline) throw Exception('offline');
      return (items: [page], maxPage: 2);
    });
    await tester.pumpWidget(app(list, ScrollController()));
    list.refresh();
    await tester.pumpAndSettle();
    expect(find.text('item 1'), findsOneWidget);
    expect(find.byType(DefaultErrorPage), findsNothing);

    offline = false;
    await tester.tap(find.textContaining('Riprova'));
    await tester.pumpAndSettle();
    expect(find.text('item 2'), findsOneWidget);
    expect(find.textContaining('Riprova'), findsNothing);
  });

  testWidgets('an error on the first page is explained', (tester) async {
    final list = PagedList<int>((_) => throw Exception('offline'));
    await tester.pumpWidget(app(list, ScrollController()));
    list.refresh();
    await tester.pumpAndSettle();

    expect(find.byType(DefaultErrorPage), findsOneWidget);
  });

  group('DropdownAlert', () {
    late Set<String> selected;

    Future<void> show(WidgetTester tester, {required bool singleChoice}) {
      selected = {'a'};
      return tester.pumpWidget(
        MaterialApp(
          home: DropdownAlert(
            label: 'Lettere',
            options: const ['a', 'b'],
            labelOf: (option) => option.toUpperCase(),
            selected: selected,
            singleChoice: singleChoice,
            onChanged: (value) => selected = value,
          ),
        ),
      );
    }

    testWidgets('allows many options', (tester) async {
      await show(tester, singleChoice: false);
      await tester.tap(find.text('B'));
      await tester.pump();

      expect(selected, {'a', 'b'});
      expect(find.text('Lettere · 2 selezionati'), findsOneWidget);
    });

    testWidgets('allows a single choice', (tester) async {
      await show(tester, singleChoice: true);
      await tester.tap(find.text('B'));
      await tester.pump();

      expect(selected, {'b'});
      expect(find.text('Lettere · B'), findsOneWidget);
    });
  });
}
