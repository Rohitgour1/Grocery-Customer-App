import 'package:project/features/deep_link/deep_link_handler.dart';
import 'package:project/features/deep_link/deep_link_target.dart';

/// Holds the incoming link until something can actually open it, then gives it
/// to whoever claims it.
///
/// Two problems this exists to solve, both of which a plain
/// `Navigator.pushNamed` at the point of arrival gets wrong:
///
/// 1. **A link almost always arrives too early.** On a cold start the OS hands
///    the URL over while the splash screen is still fetching settings, the
///    delivery location and the session. Navigating then lands on a product
///    screen with no city set, which the API answers with an empty catalogue -
///    the link "works" and shows nothing. So a link is held until
///    [markAppReady] is called, and only then opened.
///
/// 2. **An open screen should absorb its own link.** Handlers are registered by
///    the screens that display a link type, newest first, so tapping three
///    shared products in a row reloads one screen rather than stacking three.
class DeepLinkDispatcher {
  DeepLinkDispatcher._();

  static final DeepLinkDispatcher instance = DeepLinkDispatcher._();

  final List<DeepLinkHandler<DeepLinkTarget>> _handlers =
      <DeepLinkHandler<DeepLinkTarget>>[];

  GlobalDeepLinkHandler? _globalHandler;

  /// The link waiting for the app to be ready, or for a screen to claim it.
  DeepLinkTarget? _pending;

  /// False until the app has finished starting up. Links that arrive before
  /// this are queued rather than dropped.
  bool _appReady = false;

  bool get isAppReady => _appReady;

  DeepLinkTarget? get pending => _pending;

  set globalHandler(GlobalDeepLinkHandler handler) => _globalHandler = handler;

  void registerHandler(DeepLinkHandler<DeepLinkTarget> handler) {
    // Front of the list: the most recently opened screen answers first, which
    // is the one the user is looking at.
    _handlers.insert(0, handler);
  }

  void removeHandler(DeepLinkHandler<DeepLinkTarget> handler) {
    _handlers.remove(handler);
  }

  /// Called once the app has a session, a location and its settings - i.e.
  /// from the home screen, which is the first place a link can safely land.
  void markAppReady() {
    if (_appReady) return;
    _appReady = true;
    _drain();
  }

  /// Called when the app returns to a state where a link cannot be honoured,
  /// so a link arriving then is queued again rather than opened over the
  /// splash or the location picker.
  void markAppNotReady() => _appReady = false;

  void dispatch(DeepLinkTarget target) {
    _pending = target;
    if (!_appReady) return;
    _drain();
  }

  /// Offers the pending link to the open screens, then to the global handler.
  ///
  /// The link is cleared before either runs. A handler navigates, which mounts
  /// a screen, which registers its own handler and calls back in here - and a
  /// link still sitting in [_pending] at that moment would be opened a second
  /// time.
  void _drain() {
    final DeepLinkTarget? target = _pending;
    if (target == null) return;
    _pending = null;

    for (final DeepLinkHandler<DeepLinkTarget> handler in _handlers) {
      if (handler.canHandle(target)) {
        handler.handle(target);
        return;
      }
    }
    _globalHandler?.handle(target);
  }

  /// Offered to a screen that just mounted, in case the link that opened it is
  /// still waiting. No-op when there is nothing pending.
  void handlePendingIfAny() {
    if (_appReady) _drain();
  }

  /// Test seam - resets everything this singleton holds.
  void reset() {
    _handlers.clear();
    _globalHandler = null;
    _pending = null;
    _appReady = false;
  }
}
