import 'dart:async';

import 'package:better_player_plus/better_player_plus.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:miru_anime/layout/form_factor.dart';

/// Opens the video in full screen when the phone is turned on its side, and
/// closes it when the phone is straight again.
///
/// It looks at the orientation of the screen and not at the sensors, so that it
/// respects who has locked the rotation of the phone.
class FullScreenRotation with WidgetsBindingObserver {
  /// The player locks the screen when the full screen closes: the rotation is
  /// allowed again only after that.
  static const unlockDelay = Duration(milliseconds: 500);

  /// How long after that the screen can still turn by itself, because the phone
  /// was already on its side.
  static const _settleTime = Duration(seconds: 1);

  final BetterPlayerController _controller;
  FullScreenRotation(this._controller);

  bool _isLandscape = false;
  bool _isPlayerReady = false;

  /// Whether the full screen was opened by turning the phone. If it was opened
  /// with the button, only the button closes it.
  bool _isByRotation = false;

  /// Whether to ignore the screen that turns, or the full screen would open
  /// again right after the user has closed it.
  bool _isSettling = false;
  Timer? _timer;

  void start() {
    _isLandscape = _readLandscape();
    WidgetsBinding.instance.addObserver(this);
    _controller.addEventsListener(_onPlayerEvent);
    _allowRotation();
  }

  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    Device.setOrientations();
  }

  static bool _readLandscape() {
    final view = WidgetsBinding.instance.platformDispatcher.implicitView;
    return view != null && view.physicalSize.width > view.physicalSize.height;
  }

  static void _allowRotation() =>
      SystemChrome.setPreferredOrientations(DeviceOrientation.values);

  /// To call when the player can open the full screen. The phone may already be
  /// on its side.
  void onPlayerReady() {
    _isPlayerReady = true;
    if (_isLandscape) _enter();
  }

  /// To call when the full screen is shown: the player has just locked it.
  void onShown() {
    if (_isByRotation) _allowRotation();
  }

  @override
  void didChangeMetrics() {
    final isLandscape = _readLandscape();
    if (isLandscape == _isLandscape) return;
    _isLandscape = isLandscape;
    if (!_isPlayerReady) return;
    if (isLandscape) {
      if (!_isSettling) _enter();
    } else if (_isByRotation && _controller.isFullScreen) {
      _controller.exitFullScreen();
    }
  }

  void _enter() {
    if (_controller.isFullScreen) return;
    _timer?.cancel();
    _isByRotation = true;
    _controller.enterFullScreen();
  }

  void _onPlayerEvent(BetterPlayerEvent event) {
    // It can arrive twice.
    if (event.betterPlayerEventType != BetterPlayerEventType.hideFullscreen) {
      return;
    }
    // The screen is still on its side only if the user has pressed a button.
    if (_isLandscape) _isSettling = true;
    _isByRotation = false;
    _timer?.cancel();
    _timer = Timer(unlockDelay, () {
      _allowRotation();
      _timer = Timer(_settleTime, () => _isSettling = false);
    });
  }
}
