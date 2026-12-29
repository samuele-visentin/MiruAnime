import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// The kinds of screen that have a layout of their own.
enum FormFactor {
  /// In a row there are two posters and a part of the third, or one more on the
  /// largest phones.
  phone(margin: 20, posterWidth: 132, gridPosterWidth: 100),
  tablet(margin: 32, posterWidth: 132, gridPosterWidth: 140),

  /// The margins leave out the edges that some televisions cut.
  tv(margin: 33, posterWidth: 105, gridPosterWidth: 108);

  /// The space between the sides of the screen and its content.
  final double margin;

  /// The width of the posters in the horizontal lists.
  final double posterWidth;

  /// The minimum width of the posters in the grids.
  final double gridPosterWidth;

  const FormFactor({
    required this.margin,
    required this.posterWidth,
    required this.gridPosterWidth,
  });

  static const _tabletShortestSide = 600;

  static FormFactor of(BuildContext context) =>
      forSize(MediaQuery.sizeOf(context));

  static FormFactor forSize(Size size) {
    if (Device.isTv) return tv;
    return size.shortestSide >= _tabletShortestSide ? tablet : phone;
  }

  bool get isPhone => this == phone;
  bool get isTv => this == tv;
}

abstract final class Device {
  static const _channel = MethodChannel('miru_anime/device');

  /// Whether the app runs on a television, and is used with a remote control.
  static var isTv = false;

  static Future<void> init() async {
    if (defaultTargetPlatform != TargetPlatform.android) return;
    try {
      isTv = await _channel.invokeMethod<bool>('isTv') ?? false;
    } on PlatformException {
      isTv = false;
    } on MissingPluginException {
      isTv = false;
    }
    if (isTv) {
      // A remote control never touches the screen: always show the focus.
      FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.alwaysTraditional;
    }
  }

  /// Waits for the splash screen of the system to be gone. Android doesn't always say
  /// it, so the wait is short.
  static Future<void> waitForSplash() async {
    if (defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _channel
          .invokeMethod<void>('waitForSplash')
          .timeout(const Duration(milliseconds: 400), onTimeout: () {});
    } on MissingPluginException {
      // Nothing to wait for.
    }
  }

  /// Shows the page at [url] over the app: on a television, with a pointer that is
  /// moved by the remote control, and on iPhone and iPad with Safari, in a sheet.
  ///
  /// On a television, when the page goes to an address with [callbackScheme], it is closed and that
  /// address is returned. Returns null if the user closes the page.
  static Future<String?> openWebPage(String url, {String? callbackScheme}) =>
      _channel.invokeMethod<String>('openWebPage', {
        'url': url,
        'callbackScheme': callbackScheme,
      });

  /// Phones stay in portrait, bigger screens can be rotated.
  static Future<void> setOrientations() =>
      SystemChrome.setPreferredOrientations(orientations);

  static List<DeviceOrientation> get orientations => switch (formFactor) {
    null => DeviceOrientation.values,
    final formFactor => orientationsFor(formFactor),
  };

  /// Null if there is no screen.
  static FormFactor? get formFactor {
    final view = WidgetsBinding.instance.platformDispatcher.implicitView;
    if (view == null) return null;
    return FormFactor.forSize(view.physicalSize / view.devicePixelRatio);
  }

  static List<DeviceOrientation> orientationsFor(FormFactor formFactor) =>
      formFactor.isPhone
      ? const [DeviceOrientation.portraitUp, DeviceOrientation.portraitDown]
      : DeviceOrientation.values;
}

extension PagePadding on BuildContext {
  /// The space around the content of a page, bars and notches included.
  EdgeInsets get pagePadding {
    final margin = FormFactor.of(this).margin;
    final insets = MediaQuery.paddingOf(this);
    return EdgeInsets.fromLTRB(
      insets.left + margin,
      insets.top + 12,
      insets.right + margin,
      insets.bottom + 20,
    );
  }

  /// Like [pagePadding], but only at the sides.
  EdgeInsets get sidePadding => pagePadding.copyWith(top: 0, bottom: 0);
}
