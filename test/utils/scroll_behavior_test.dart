import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/logic/paged_list.dart';
import 'package:miru_anime/utils/no_scroll_behavior.dart';
import 'package:miru_anime/widgets/horizontal_strip.dart';
import 'package:miru_anime/widgets/paged_list_view.dart';
import 'package:miru_anime/widgets/refresh_indicator.dart';

void main() {
  const everySystem = TargetPlatformVariant({
    TargetPlatform.android,
    TargetPlatform.iOS,
  });

  Future<void> open(WidgetTester tester, Widget child) => tester.pumpWidget(
    MaterialApp(
      scrollBehavior: const NoScrollBehavior(),
      home: Scaffold(body: child),
    ),
  );

  ScrollPosition position(WidgetTester tester) =>
      tester.state<ScrollableState>(find.byType(Scrollable).first).position;

  Future<void> expectBounce(
    WidgetTester tester, {
    required Offset pull,
    required Matcher past,
    required double rest,
  }) async {
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(Scrollable).first),
    );
    // The first movement only starts the scrolling.
    await gesture.moveBy(pull / 4);
    await gesture.moveBy(pull);
    await tester.pump();
    expect(position(tester).pixels, past);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(position(tester).pixels, moreOrLessEquals(rest, epsilon: 0.5));
  }

  testWidgets('a vertical list bounces at both ends', (tester) async {
    await open(
      tester,
      ListView(
        children: [for (var i = 0; i < 30; i++) const SizedBox(height: 100)],
      ),
    );
    await expectBounce(
      tester,
      pull: const Offset(0, 200),
      past: lessThan(-20),
      rest: 0,
    );
    final end = position(tester).maxScrollExtent;
    position(tester).jumpTo(end);
    await expectBounce(
      tester,
      pull: const Offset(0, -200),
      past: greaterThan(end + 20),
      rest: end,
    );
  }, variant: everySystem);

  testWidgets('a row of covers bounces at both ends', (tester) async {
    await open(
      tester,
      HorizontalStrip(
        count: 12,
        itemWidth: 150,
        itemBuilder: (_, width) => SizedBox(width: width, height: 200),
      ),
    );
    await expectBounce(
      tester,
      pull: const Offset(200, 0),
      past: lessThan(-20),
      rest: 0,
    );
    final end = position(tester).maxScrollExtent;
    position(tester).jumpTo(end);
    await expectBounce(
      tester,
      pull: const Offset(-200, 0),
      past: greaterThan(end + 20),
      rest: end,
    );
  }, variant: everySystem);

  testWidgets('pulling down still refreshes the page', (tester) async {
    var refreshes = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: themeAppPurple,
        scrollBehavior: const NoScrollBehavior(),
        home: AppRefreshIndicator(
          onRefresh: () async => refreshes++,
          child: ListView(
            children: [
              for (var i = 0; i < 30; i++) const SizedBox(height: 100),
            ],
          ),
        ),
      ),
    );
    await tester.fling(find.byType(ListView), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();
    expect(refreshes, 1);
    expect(position(tester).pixels, 0);
  }, variant: everySystem);

  testWidgets('a list with other pages bounces only after the last', (
    tester,
  ) async {
    final requests = <int>[];
    final secondPage = Completer<({List<int> items, int maxPage})>();
    final page = (items: List.generate(10, (i) => i), maxPage: 2);
    final list = PagedList<int>((number) async {
      requests.add(number);
      return number == 1 ? page : secondPage.future;
    });
    addTearDown(list.dispose);
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await list.refresh();
    await open(
      tester,
      PagedListView<int>(
        list: list,
        controller: controller,
        loading: const SizedBox(),
        builder: (items) => ListView(
          controller: controller,
          children: [for (final _ in items) const SizedBox(height: 100)],
        ),
      ),
    );

    // The second page is requested, but it has not arrived.
    final end = controller.position.maxScrollExtent;
    controller.jumpTo(end);
    await tester.pump();
    final gesture = await tester.startGesture(const Offset(400, 300));
    await gesture.moveBy(const Offset(0, -50));
    await gesture.moveBy(const Offset(0, -200));
    await tester.pump();
    expect(requests, [1, 2]);
    expect(controller.offset, end);
    await gesture.up();

    secondPage.complete(page);
    await tester.pumpAndSettle();
    final newEnd = controller.position.maxScrollExtent;
    expect(newEnd, greaterThan(end));
    controller.jumpTo(newEnd);
    await expectBounce(
      tester,
      pull: const Offset(0, -200),
      past: greaterThan(newEnd + 20),
      rest: newEnd,
    );
  }, variant: everySystem);
}
