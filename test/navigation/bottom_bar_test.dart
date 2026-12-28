import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/navigation/app_tab.dart';
import 'package:miru_anime/navigation/bottom_bar.dart';
import 'package:miru_anime/widgets/lens_motion.dart';
import 'package:provider/provider.dart';

import '../support/app.dart';

void main() {
  group('LensMotion', () {
    late LensMotion motion;
    const size = Size(300, 50);

    void create(WidgetTester tester) {
      motion = LensMotion(tester);
      addTearDown(motion.dispose);
      motion.moveTo(0);
    }

    testWidgets('appears in the right place', (tester) async {
      motion = LensMotion(tester);
      addTearDown(motion.dispose);
      expect(motion.isVisible, isFalse);
      motion.moveTo(2);
      expect(motion.position, 2);
      await tester.pumpAndSettle();

      expect(motion.rectIn(size, 3), const Rect.fromLTWH(200, 0, 100, 50));
      motion.hide();
      await tester.pumpAndSettle();
      expect(motion.isVisible, isFalse);
    });

    testWidgets('follows a target that changes at every frame', (tester) async {
      create(tester);
      await tester.pumpAndSettle();
      for (var i = 1; i <= 30; i++) {
        final before = motion.position;
        motion.moveTo(i / 15);
        await tester.pump(const Duration(milliseconds: 16));
        if (i > 1) expect(motion.position, greaterThan(before));
      }
      expect(motion.position, closeTo(2, 0.35));
      // It is longer and thinner while it moves.
      final rect = motion.rectIn(size, 3);
      expect(rect.width, greaterThan(100));
      expect(rect.height, lessThan(50));

      await tester.pumpAndSettle();
      expect(motion.position, 2);
      expect(motion.rectIn(size, 3).size, const Size(100, 50));
    });

    testWidgets('gets bigger under the finger', (tester) async {
      create(tester);
      motion.isLifted = true;
      await tester.pumpAndSettle();
      expect(motion.rectIn(size, 3).height, greaterThan(50));

      motion.isLifted = false;
      await tester.pumpAndSettle();
      expect(motion.rectIn(size, 3).height, 50);
    });

    testWidgets('keeps its shape if it is not liquid', (tester) async {
      create(tester);
      await tester.pumpAndSettle();
      motion
        ..isLiquid = false
        ..isLifted = true
        ..moveTo(2);
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        expect(motion.rectIn(size, 3).width, closeTo(100, 0.01));
        expect(motion.rectIn(size, 3).height, closeTo(50, 0.01));
      }
      expect(motion.position, greaterThan(0));
      await tester.pumpAndSettle();
      expect(motion.position, 2);
    });

    testWidgets('can go to its place without moving', (tester) async {
      create(tester);
      motion
        ..isStill = true
        ..moveTo(1)
        ..isLifted = true;

      expect(motion.position, 1);
      expect(motion.lift, 0);
      expect(tester.binding.transientCallbackCount, 0);
    });
  });

  group('the bottom bar', () {
    late CurrentTab current;
    late List<Object?> haptics;

    Future<void> show(
      WidgetTester tester, {
      TargetPlatform platform = TargetPlatform.iOS,
      AppTab tab = AppTab.home,
    }) async {
      tester.useScreen(phone);
      haptics = [];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'HapticFeedback.vibrate') {
            haptics.add(call.arguments);
          }
          return null;
        },
      );
      current = CurrentTab()..value = tab;
      addTearDown(current.dispose);
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: current,
          child: MaterialApp(
            theme: themeAppPurple.copyWith(platform: platform),
            home: const Scaffold(
              body: Align(
                alignment: Alignment.bottomCenter,
                child: AppBottomBar(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Offset centerOf(WidgetTester tester, AppTab tab) =>
        tester.getCenter(find.bySemanticsLabel(tab.label).last);

    Future<TestGesture> slide(
      WidgetTester tester,
      AppTab from,
      AppTab to,
    ) async {
      final start = centerOf(tester, from);
      final step = (centerOf(tester, to) - start) / 10;
      final gesture = await tester.startGesture(start);
      for (var i = 0; i < 10; i++) {
        await gesture.moveBy(step);
        await tester.pump(const Duration(milliseconds: 16));
      }
      return gesture;
    }

    testWidgets('opens the tab where the finger stops', (tester) async {
      await show(tester);
      final gesture = await slide(tester, AppTab.home, AppTab.settings);
      // The page changes only when the finger goes up.
      expect(current.value, AppTab.home);
      expect(haptics, List.filled(2, 'HapticFeedbackType.selectionClick'));

      await gesture.up();
      await tester.pumpAndSettle();
      expect(current.value, AppTab.settings);
    });

    testWidgets('goes to the nearest tab', (tester) async {
      await show(tester);
      final home = centerOf(tester, AppTab.home);
      final distance = centerOf(tester, AppTab.list) - home;
      await tester.timedDragFrom(
        home,
        distance * 0.4,
        const Duration(milliseconds: 300),
      );
      await tester.pumpAndSettle();
      expect(current.value, AppTab.home);
      expect(haptics, isEmpty);

      await tester.timedDragFrom(
        home,
        distance * 0.6,
        const Duration(milliseconds: 300),
      );
      await tester.pumpAndSettle();
      expect(current.value, AppTab.list);
    });

    testWidgets('stays on the last tab if the finger goes out', (tester) async {
      await show(tester);
      await tester.dragFrom(
        centerOf(tester, AppTab.home),
        const Offset(600, -200),
      );
      await tester.pumpAndSettle();
      expect(current.value, AppTab.settings);
    });

    testWidgets('an interrupted slide changes nothing', (tester) async {
      await show(tester);
      final gesture = await slide(tester, AppTab.home, AppTab.settings);
      await gesture.cancel();
      await tester.pumpAndSettle();
      expect(current.value, AppTab.home);
    });

    testWidgets('a slide starts also from the search', (tester) async {
      await show(tester, tab: AppTab.explore);
      final gesture = await slide(tester, AppTab.home, AppTab.list);
      await gesture.up();
      await tester.pumpAndSettle();
      expect(current.value, AppTab.list);
    });

    testWidgets('a tap still works, without vibrations', (tester) async {
      await show(tester);
      for (final tab in [AppTab.settings, AppTab.explore, AppTab.list]) {
        await tester.tapAt(centerOf(tester, tab));
        await tester.pumpAndSettle();
        expect(current.value, tab);
      }
      expect(haptics, isEmpty);
    });

    testWidgets('VoiceOver reads every tab once', (tester) async {
      final semantics = tester.ensureSemantics();
      await show(tester);
      for (final tab in AppTab.values) {
        final node = find.semantics.byLabel(tab.label);
        expect(node, findsOne);
        expect(
          node,
          isSemantics(
            isButton: true,
            hasTapAction: true,
            isSelected: tab == AppTab.home,
          ),
        );
      }
      semantics.dispose();
    });

    testWidgets('with less motion nothing is animated', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(reduceMotion: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await show(tester);
      final gesture = await slide(tester, AppTab.home, AppTab.list);
      expect(tester.binding.transientCallbackCount, 0);
      await gesture.up();
      await tester.pumpAndSettle();
      expect(current.value, AppTab.list);
    });

    testWidgets('on Android it slides too, with a lens that never lifts', (
      tester,
    ) async {
      await show(tester, platform: TargetPlatform.android);
      final gesture = await slide(tester, AppTab.home, AppTab.settings);
      await tester.pumpAndSettle();
      await gesture.up();
      await tester.pumpAndSettle();
      expect(current.value, AppTab.settings);
    });
  });
}
