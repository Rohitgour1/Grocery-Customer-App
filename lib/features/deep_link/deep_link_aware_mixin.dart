import 'package:flutter/widgets.dart';
import 'package:project/features/deep_link/deep_link_dispatcher.dart';
import 'package:project/features/deep_link/deep_link_handler.dart';
import 'package:project/features/deep_link/deep_link_target.dart';

/// Lets a screen claim links of the type it already displays.
///
/// Mix into the [State] of a screen that shows one kind of target, implement
/// [createDeepLinkHandler], and links of that type arriving while the screen is
/// open are handed to it - typically to reload with the new id - instead of
/// pushing another copy of the same screen on top.
///
/// The screen also checks for a link still waiting when it mounts, which is
/// what makes a cold-start link work: the app opens, the global handler pushes
/// the screen, and the screen then picks the link up and loads it.
mixin DeepLinkAware<S extends StatefulWidget, T extends DeepLinkTarget>
    on State<S> {
  final DeepLinkDispatcher _dispatcher = DeepLinkDispatcher.instance;

  late final DeepLinkHandler<T> _handler = createDeepLinkHandler();

  DeepLinkHandler<T> createDeepLinkHandler();

  /// Whether a link waiting at mount time should be picked up by this screen.
  bool get shouldHandlePendingLink => true;

  @override
  void initState() {
    super.initState();
    _dispatcher.registerHandler(_handler as DeepLinkHandler<DeepLinkTarget>);
    if (shouldHandlePendingLink) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _dispatcher.handlePendingIfAny();
      });
    }
  }

  @override
  void dispose() {
    _dispatcher.removeHandler(_handler as DeepLinkHandler<DeepLinkTarget>);
    super.dispose();
  }
}
