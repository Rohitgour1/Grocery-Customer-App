import 'package:project/helper/utils/generalImports.dart';

@pragma('vm:entry-point')
class LocalAwesomeNotification {
  static AwesomeNotifications? notification = AwesomeNotifications();

  static FirebaseMessaging? messagingInstance = FirebaseMessaging.instance;

  static LocalAwesomeNotification? localNotification =
      LocalAwesomeNotification();

  static late StreamSubscription<RemoteMessage>? foregroundStream;

  final List<int> highIntensityVibrationPattern = [0, 500, 200, 500]; // Example

  static late StreamSubscription<RemoteMessage>? onMessageOpen;
  static StreamSubscription<RemoteMessage>? onMessageOpenedStream;


  init(BuildContext context) async {
    if (notification != null &&
        messagingInstance != null &&
        localNotification != null) {
      disposeListeners().then((value) async {
        await requestPermission(context: context);
        notification = AwesomeNotifications();
        messagingInstance = FirebaseMessaging.instance;
        localNotification = LocalAwesomeNotification();

        await notification?.initialize(
          'resource://mipmap/ic_launcher',
          [
            NotificationChannel(
              channelKey: "basic_notifications",
              channelName: 'Basic notifications',
              channelDescription: 'Notification channel',
              playSound: true,
              enableVibration: true,
              importance: NotificationImportance.High,
              ledColor: context.colors.brandBackgroundDefault,
            ),
          ],
          channelGroups: [
            NotificationChannelGroup(
              channelGroupKey: "Basic notifications",
              channelGroupName: 'Basic notifications',
            ),
          ],
          debug: kDebugMode,
        );

        await registerListeners(context);

        await listenTap(context);
      });
    } else {
      await requestPermission(context: context);
      notification = AwesomeNotifications();
      messagingInstance = FirebaseMessaging.instance;
      localNotification = LocalAwesomeNotification();

      await notification?.initialize(
        'resource://mipmap/ic_launcher',
        [
          NotificationChannel(
            channelKey: "basic_notifications",
            channelName: 'Basic notifications',
            channelDescription: 'Notification channel',
            playSound: true,
            enableVibration: true,
            importance: NotificationImportance.High,
            ledColor: context.colors.brandBackgroundDefault,
          ),
        ],
        channelGroups: [
          NotificationChannelGroup(
            channelGroupKey: "Basic notifications",
            channelGroupName: 'Basic notifications',
          ),
        ],
        debug: kDebugMode,
      );
      await registerListeners(context);

      await listenTap(context);
    }
  }

  requestNotificationPermission(BuildContext context) async {
    await requestPermission(context: context);
  }

  @pragma('vm:entry-point')
  static Future<void> onActionNotificationMethod(ReceivedAction data) async {
    _navigateForNotification(Map<String, dynamic>.from(data.payload ?? {}));
  }

  static listenTap(BuildContext context) {
    try {
      notification?.setListeners(
        onDismissActionReceivedMethod: (receivedAction) async {},
        onNotificationDisplayedMethod: (receivedNotification) async {},
        onNotificationCreatedMethod: (receivedNotification) async {},
        onActionReceivedMethod: onActionNotificationMethod,
      );
    } catch (e) {
      if (kDebugMode) {
        debugPrint("ERROR IS ${e.toString()}");
      }
    }
  }

  createImageNotification({
    required RemoteMessage data,
    required bool isLocked,
  }) async {
    try {
      await notification?.createNotification(
        content: NotificationContent(
          id: Random().nextInt(5000),
          color: KigenPrimitives.fallback.primary500,
          title: data.data["title"],
          locked: isLocked,
          payload: Map.from(data.data),
          autoDismissible: true,
          showWhen: true,
          notificationLayout: NotificationLayout.BigPicture,
          body: data.data["message"],
          wakeUpScreen: true,
          largeIcon: data.data["image"],
          bigPicture: data.data["image"],
          channelKey: "basic_notifications",
        ),
      );
    } catch (e) {
      if (kDebugMode) {
        debugPrint("ERROR IS ${e.toString()}");
      }
    }
  }

  createNotification({
    required RemoteMessage data,
    required bool isLocked,
  }) async {
    try {
      await notification?.createNotification(
        content: NotificationContent(
          id: Random().nextInt(5000),
          color: KigenPrimitives.fallback.primary500,
          title: data.data["title"],
          locked: isLocked,
          payload: Map.from(data.data),
          autoDismissible: true,
          showWhen: true,
          notificationLayout: NotificationLayout.Default,
          body: data.data["message"],
          wakeUpScreen: true,
          channelKey: "basic_notifications",
        ),
      );
    } catch (e) {
      if (kDebugMode) {
        debugPrint("ERROR IS ${e.toString()}");
      }
    }
  }

  requestPermission({required BuildContext context}) async {
    try {
      PermissionStatus notificationPermissionStatus =
          await Permission.notification.status;

      if (notificationPermissionStatus.isPermanentlyDenied) {
        if (!Constant.session.getBoolData(
          SessionManager.keyPermissionNotificationHidePromptPermanently,
        )) {
          showModalBottomSheet(
            context: context,
            builder: (context) {
              return Wrap(
                children: [
                  PermissionHandlerBottomSheet(
                    titleJsonKey: notificationPermissionTitleLabel,
                    messageJsonKey: notificationPermissionMessageLabel,
                    sessionKeyForAskNeverShowAgain: SessionManager
                        .keyPermissionNotificationHidePromptPermanently,
                  ),
                ],
              );
            },
          );
        }
      } else if (notificationPermissionStatus.isDenied) {
        await messagingInstance?.requestPermission(
          alert: true,
          announcement: false,
          badge: true,
          carPlay: false,
          criticalAlert: false,
          provisional: false,
          sound: true,
        );

        Permission.notification.request();
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint("ERROR IS ${e.toString()}");
      }
    }
  }

  @pragma('vm:entry-point')
  static Future<void> onBackgroundMessageHandler(RemoteMessage data) async {
    await Firebase.initializeApp();
    try {
      if (data.notification == null) {
        if (Platform.isAndroid) {
          if (data.data["image"] == "" || data.data["image"] == null) {
            localNotification?.createNotification(isLocked: false, data: data);
          } else {
            localNotification?.createImageNotification(
              isLocked: false,
              data: data,
            );
          }
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint("ISSUE ${e.toString()}");
      }
    }
  }

  static foregroundNotificationHandler() async {
    try {
      onMessageOpen = FirebaseMessaging.onMessage.listen((
        RemoteMessage message,
      ) {
        if (message.notification == null) {
          if (Platform.isAndroid) {
            if (message.data["image"] == "" || message.data["image"] == null) {
              localNotification?.createNotification(
                isLocked: false,
                data: message,
              );
            } else {
              localNotification?.createImageNotification(
                isLocked: false,
                data: message,
              );
            }
          }
        }
      });
    } catch (e) {
      if (kDebugMode) {
        debugPrint("ISSUE ${e.toString()}");
      }
    }
  }

  static terminatedStateNotificationHandler() async {
    try {
      RemoteMessage? message = await messagingInstance?.getInitialMessage();

      if (message == null) {
        return;
      }

      // Use a more robust navigation method
      Future.delayed(Duration.zero, () {
        _handleNotificationNavigation(message);
      });
      if (message.notification == null) {
        // Create notification as before
        if (message.data["image"] == "" || message.data["image"] == null) {
          localNotification?.createNotification(isLocked: false, data: message);
        } else {
          localNotification?.createImageNotification(
            isLocked: false,
            data: message,
          );
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint("Terminated State Handler Error: ${e.toString()}");
      }
    }
  }

  static void _handleNotificationNavigation(RemoteMessage message) {
    _navigateForNotification(Map<String, dynamic>.from(message.data));
  }

  /// The single place a notification turns into a screen.
  ///
  /// There used to be two of these — one for the awesome_notifications tap
  /// action, one for `onMessageOpenedApp` — with the same switch copied into
  /// both. A single tap fires both paths, so every notification pushed its
  /// screen twice, which is why order 707 was fetched twice per tap and the
  /// back stack filled with copies. The `isNavigating` flag was meant to stop
  /// that and does not: it opens again a second later, and the two handlers do
  /// not reliably observe each other's write.
  ///
  /// Collapsing them removes the race as well as the drift the copies had
  /// already accumulated (only one of them read `type_name`). Duplicates are
  /// now prevented structurally by [pushOrRevealNamed] rather than by timing,
  /// so a second handler firing is harmless.
  static String? _lastNotificationKey;
  static DateTime? _lastNotificationTime;

  static String _extractOrderId(Map<String, dynamic> payload, String defaultId) {
    final orderId = payload["order_id"]?.toString();
    if (orderId != null && orderId.isNotEmpty && orderId != "null") {
      return orderId;
    }
    final typeId = payload["type_id"]?.toString();
    if (typeId != null && typeId.isNotEmpty && typeId != "null") {
      return typeId;
    }
    return defaultId;
  }

  /// The single place a notification turns into a screen.
  ///
  /// There used to be two of these — one for the awesome_notifications tap
  /// action, one for `onMessageOpenedApp` — with the same switch copied into
  /// both. A single tap fires both paths, so every notification pushed its
  /// screen twice, which is why order 707 was fetched twice per tap and the
  /// back stack filled with copies. The `isNavigating` flag was meant to stop
  /// that and does not: it opens again a second later, and the two handlers do
  /// not reliably observe each other's write.
  ///
  /// Collapsing them removes the race as well as the drift the copies had
  /// already accumulated (only one of them read `type_name`). Duplicates are
  /// now prevented structurally by [pushOrRevealNamed] rather than by timing,
  /// so a second handler firing is harmless.
  static void _navigateForNotification(Map<String, dynamic> payload) {
    final String notificationType = payload["type"]?.toString() ?? "";
    final String rawId = payload["id"]?.toString() ?? "";
    final String extractedOrderId = _extractOrderId(payload, rawId);
    final String dedupKey = "$notificationType:$rawId:$extractedOrderId";

    final now = DateTime.now();
    if (_lastNotificationKey == dedupKey &&
        _lastNotificationTime != null &&
        now.difference(_lastNotificationTime!) < const Duration(milliseconds: 800)) {
      if (kDebugMode) {
        debugPrint("Ignoring duplicate notification navigation event for $dedupKey");
      }
      return;
    }
    _lastNotificationKey = dedupKey;
    _lastNotificationTime = now;

    final String notificationTypeId = rawId;

    if (kDebugMode) {
      debugPrint("NOTIFICATION payload: $payload");
    }

    Future.delayed(Duration.zero, () {
      final BuildContext? context = navigatorKey.currentContext;
      if (context == null || !context.mounted) return;

      // Detail APIs send the session's X-Module-Id, so switch before pushing.
      final String moduleId = payload["module_id"]?.toString() ?? "";
      final ModuleProvider moduleProvider = context.read<ModuleProvider>();
      if (moduleProvider.switchModule(moduleId)) {
        unawaited(moduleProvider.refreshForActiveModule(context));
      }

      String appName() => getTranslatedValue(context, appNameLabel);

      if (notificationType == "default" || notificationType == "user") {
        pushOrRevealNamed(notificationListScreen);
      } else if (notificationType == "category") {
        if (payload["has_child"] == "true") {
          pushOrRevealNamed(
            categoryListScreen,
            arguments: [
              ScrollController(),
              payload["type_name"] ?? notificationType,
              notificationTypeId,
            ],
          );
        } else {
          pushOrRevealNamed(
            productListScreen,
            arguments: [
              "category",
              notificationTypeId,
              payload["type_name"] ?? appName(),
            ],
          );
        }
      } else if (notificationType == "product") {
        pushOrRevealNamed(
          productDetailScreen,
          arguments: [
            notificationTypeId,
            payload["type_name"] ?? appName(),
            null,
          ],
        );
      } else if (notificationType == "product_request") {
        if (notificationTypeId == "") {
          pushOrRevealNamed(productRequestsScreen);
        } else {
          pushOrRevealNamed(
            productDetailScreen,
            arguments: [
              notificationTypeId,
              payload["type_name"] ?? appName(),
              ProductListItem(
                id: notificationTypeId,
                name: payload["Product"] ?? appName(),
              ),
            ],
          );
        }
      } else if (notificationType == "order") {
        pushOrRevealNamed(
          orderDetailScreen,
          arguments: [extractedOrderId, "notification"],
        );
      } else if (notificationType == "return_request") {
        pushOrRevealNamed(
          orderDetailScreen,
          arguments: [extractedOrderId, "notification"],
        );
      } else if (notificationType == "cart") {
        pushOrRevealNamed(cartScreen);
      } else if (notificationType == "url") {
        launchUrl(
          Uri.parse(notificationTypeId),
          mode: LaunchMode.externalApplication,
        );
      }
    });
  }

  static registerListeners(context) async {
    try {
      FirebaseMessaging.onBackgroundMessage(onBackgroundMessageHandler);
      messagingInstance?.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );
      await foregroundNotificationHandler();
      await terminatedStateNotificationHandler();

      await onMessageOpenedStream?.cancel();
      onMessageOpenedStream = FirebaseMessaging.onMessageOpenedApp.listen((
        remoteMessage,
      ) {
        _handleNotificationNavigation(remoteMessage);
      });
    } catch (e) {
      if (kDebugMode) {
        debugPrint("ERROR IS ${e.toString()}");
      }
    }
  }

  Future disposeListeners() async {
    try {
      await onMessageOpen?.cancel();
      await foregroundStream?.cancel();
      await onMessageOpenedStream?.cancel();
      onMessageOpenedStream = null;
    } catch (e) {
      if (kDebugMode) {
        debugPrint("ERROR IS ${e.toString()}");
      }
    }
  }
}
