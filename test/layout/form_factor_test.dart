import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miru_anime/layout/form_factor.dart';

void main() {
  tearDown(() => Device.isTv = false);

  test('the size tells phones from tablets, however they are held', () {
    expect(FormFactor.forSize(const Size(390, 844)), FormFactor.phone);
    expect(FormFactor.forSize(const Size(844, 390)), FormFactor.phone);
    expect(FormFactor.forSize(const Size(820, 1180)), FormFactor.tablet);
    expect(FormFactor.forSize(const Size(1180, 820)), FormFactor.tablet);
  });

  test('a television is never a phone, even if it is as small', () {
    Device.isTv = true;
    expect(FormFactor.forSize(const Size(960, 540)), FormFactor.tv);
  });

  test('only phones are locked in portrait', () {
    expect(
      Device.orientationsFor(FormFactor.phone),
      isNot(contains(DeviceOrientation.landscapeLeft)),
    );
    expect(
      Device.orientationsFor(FormFactor.tablet),
      contains(DeviceOrientation.landscapeLeft),
    );
  });

  group('Device.init', () {
    const channel = MethodChannel('miru_anime/device');
    late TestDefaultBinaryMessenger messenger;

    setUp(() {
      messenger =
          TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
    });

    tearDown(() {
      messenger.setMockMethodCallHandler(channel, null);
      debugDefaultTargetPlatformOverride = null;
      FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.automatic;
    });

    test('recognizes a television, and always shows the focus on it', () async {
      messenger.setMockMethodCallHandler(channel, (_) async => true);
      await Device.init();

      expect(Device.isTv, isTrue);
      expect(
        FocusManager.instance.highlightMode,
        FocusHighlightMode.traditional,
      );
    });

    test('an error does not stop the app', () async {
      messenger.setMockMethodCallHandler(
        channel,
        (_) => throw PlatformException(code: 'error'),
      );
      await Device.init();

      expect(Device.isTv, isFalse);
    });
  });
}
