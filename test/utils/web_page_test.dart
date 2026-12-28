import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miru_anime/layout/form_factor.dart';
import 'package:miru_anime/utils/web_page.dart';
import 'package:url_launcher_platform_interface/link.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('miru_anime/device');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late List<MethodCall> calls;
  late _FakeLauncher launcher;
  String? answer;

  setUp(() {
    calls = [];
    answer = null;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return answer;
    });
    UrlLauncherPlatform.instance = launcher = _FakeLauncher();
  });
  tearDown(() {
    Device.isTv = false;
    messenger.setMockMethodCallHandler(channel, null);
  });

  test('Android phones and tablets use the browser of the system', () async {
    expect(await openWebPage('https://a.it/news'), isTrue);
    expect(await openWebPage('https://a.it/app', inBrowser: true), isTrue);
    expect(launcher.modes, [
      PreferredLaunchMode.inAppBrowserView,
      PreferredLaunchMode.externalApplication,
    ]);
    expect(calls, isEmpty);
  });

  test('iPhone and iPad use the sheet with Safari', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    expect(await openWebPage('https://a.it/news'), isTrue);
    expect(calls.single.method, 'openWebPage');
    expect(launcher.modes, isEmpty);
    // The downloads need the whole browser.
    expect(await openWebPage('https://a.it/app', inBrowser: true), isTrue);
    expect(launcher.modes, [PreferredLaunchMode.externalApplication]);
  });

  test('televisions use the page for the remote control', () async {
    Device.isTv = true;
    expect(await openWebPage('https://a.it/news'), isTrue);
    expect(calls.single.method, 'openWebPage');
    expect(calls.single.arguments, {
      'url': 'https://a.it/news',
      'callbackScheme': null,
    });
    expect(launcher.modes, isEmpty);
  });

  test('only web addresses are opened', () async {
    expect(await openWebPage(''), isFalse);
    expect(await openWebPage('/news'), isFalse);
    expect(await openWebPage('javascript:alert(1)'), isFalse);
    expect(launcher.modes, isEmpty);
  });

  test('an error of the system is not thrown', () async {
    launcher.fails = true;
    expect(await openWebPage('https://a.it'), isFalse);
  });

  test('the login on televisions returns the final address', () async {
    Future<String> logIn() => const TvWebAuth().authenticate(
      callbackUrlScheme: 'miruanime',
      url: 'https://a.it/login',
      redirectUrl: 'miruanime://oauth',
    );
    answer = 'miruanime://oauth?code=1';
    expect(await logIn(), answer);
    expect(calls.single.arguments['callbackScheme'], 'miruanime');

    // The user closed the page.
    answer = null;
    await expectLater(logIn(), throwsA(isA<PlatformException>()));
  });
}

class _FakeLauncher extends UrlLauncherPlatform {
  final modes = <PreferredLaunchMode>[];
  var fails = false;

  @override
  LinkDelegate? get linkDelegate => null;

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    if (fails) throw PlatformException(code: 'ERROR');
    modes.add(options.mode);
    return true;
  }
}
