import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:project/features/deep_link/deep_link_dispatcher.dart';
import 'package:project/features/deep_link/deep_link_handler.dart';
import 'package:project/features/deep_link/deep_link_navigator.dart';
import 'package:project/features/deep_link/deep_link_target.dart';

/// Listens for links for as long as the app is alive, and hands each one to
/// [DeepLinkDispatcher].
///
/// Wraps the app rather than living in a screen: a link can arrive at any
/// moment, including while the app is in the background, and the widget that
/// receives it must not be one that comes and goes.
class DeepLinkListener extends StatefulWidget {
  const DeepLinkListener({required this.child, super.key});

  final Widget child;

  @override
  State<DeepLinkListener> createState() => _DeepLinkListenerState();
}

class _DeepLinkListenerState extends State<DeepLinkListener> {
  final AppLinks _appLinks = AppLinks();
  final DeepLinkDispatcher _dispatcher = DeepLinkDispatcher.instance;

  StreamSubscription<Uri>? _subscription;

  @override
  void initState() {
    super.initState();
    _dispatcher.globalHandler = GlobalDeepLinkHandler(
      onLink: (DeepLinkTarget target) =>
          const DeepLinkNavigator().open(target),
    );
    // `uriLinkStream` replays the link the app was launched with, so a cold
    // start needs no separate initial-link read.
    //
    // `onError` is not optional here. The stream carries every URI the OS
    // hands this app, including ones other plugins registered - Google
    // Sign-In's OAuth redirect among them - and anything a stranger can put in
    // a message. An unparseable one must be dropped, not thrown into the zone
    // as an uncaught async error.
    _subscription = _appLinks.uriLinkStream.listen(
      _onLink,
      onError: (Object error) => debugPrint("Deep link stream error: $error"),
    );
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  void _onLink(Uri uri) {
    final DeepLinkTarget? target = _safeParse(uri);
    // Not ours - an OAuth redirect, or a URL shape this app has no screen for.
    // Silence is correct: the plugin that owns it is also listening.
    if (target == null) return;

    // After the frame, so a link arriving mid-build does not navigate out from
    // under a widget that is still being laid out.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _dispatcher.dispatch(target);
    });
  }

  DeepLinkTarget? _safeParse(Uri uri) {
    try {
      return DeepLinkTarget.parse(uri);
    } catch (e) {
      debugPrint("Deep link could not be read ($uri): $e");
      return null;
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
