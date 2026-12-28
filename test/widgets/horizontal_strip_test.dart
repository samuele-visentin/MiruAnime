import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miru_anime/layout/form_factor.dart';
import 'package:miru_anime/widgets/horizontal_strip.dart';

import '../support/app.dart';

void main() {
  Future<void> show(
    WidgetTester tester,
    Size size, {
    int count = 20,
    double itemWidth = 118,
    double peek = 0.35,
  }) {
    tester.useScreen(size);
    return tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery.fromView(
          view: tester.view,
          child: Align(
            alignment: Alignment.topLeft,
            child: HorizontalStrip(
              count: count,
              itemWidth: itemWidth,
              peek: peek,
              itemBuilder: (index, width) =>
                  SizedBox(key: ValueKey(index), width: width, height: 50),
            ),
          ),
        ),
      ),
    );
  }

  for (final size in [
    const Size(320, 640),
    const Size(360, 740),
    phone,
    const Size(411, 914),
    const Size(820, 1180),
    tablet,
    television,
  ]) {
    testWidgets('an element is cut by the edge on $size', (tester) async {
      for (final itemWidth in [100.0, 118.0, 132.0, 236.0, 280.0]) {
        await show(tester, size, itemWidth: itemWidth);
        final items = [
          for (var i = 0; i < 20; i++) tester.getRect(find.byKey(ValueKey(i))),
        ];
        final atEdge = items.singleWhere(
          (item) => item.left < size.width && item.right > size.width,
        );

        expect(
          (size.width - atEdge.left) / atEdge.width,
          moreOrLessEquals(0.35, epsilon: 0.01),
        );
        // Not too far from what was asked for.
        expect(atEdge.width / itemWidth, inInclusiveRange(0.7, 1.4));
      }
    });
  }

  testWidgets('one element more than the whole ones is cut too', (
    tester,
  ) async {
    await show(tester, phone, count: 3);

    final last = tester.getRect(find.byKey(const ValueKey(2)));
    expect(last.left, lessThan(phone.width));
    expect(last.right, greaterThan(phone.width));
  });

  testWidgets('with nothing to scroll the width is the one asked for', (
    tester,
  ) async {
    await show(tester, tablet, count: 2);

    expect(tester.getSize(find.byKey(const ValueKey(0))).width, 118);
  });

  testWidgets('a single large element stays in the page', (tester) async {
    await show(tester, phone, count: 1, itemWidth: 600);

    expect(
      tester.getRect(find.byKey(const ValueKey(0))).right,
      phone.width - FormFactor.phone.margin,
    );
  });
}
