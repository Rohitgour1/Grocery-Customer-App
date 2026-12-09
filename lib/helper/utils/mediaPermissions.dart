import 'package:project/helper/utils/generalImports.dart';

/// Asking for the microphone and the camera, in one place.
///
/// Both flows were written out twice inside the search screen — once for iOS,
/// once for Android, ~200 lines between them — and the two copies had already
/// drifted: the Android arm requests again on `isDenied`, the iOS arm shows the
/// settings sheet instead. Behaviour here is the union of what those two did,
/// which is what each platform's copy was reaching for.
///
/// [onGranted] runs only when the permission is held. Everything else — the
/// re-request, the "open settings" sheet, and honouring the user's
/// "don't ask again" — happens inside.
class MediaPermissions {
  const MediaPermissions._();

  /// Microphone, for voice search.
  static Future<void> requestMicrophone(
    BuildContext context, {
    required VoidCallback onGranted,
  }) => _request(
    context,
    permission: Permission.microphone,
    titleJsonKey: microphonePermissionTitleLabel,
    messageJsonKey: microphonePermissionMessageLabel,
    neverAskKey: SessionManager.keyPermissionMicrophoneHidePromptPermanently,
    onGranted: onGranted,
  );

  /// Camera, for the barcode scanner.
  static Future<void> requestCamera(
    BuildContext context, {
    required VoidCallback onGranted,
  }) => _request(
    context,
    permission: Permission.camera,
    titleJsonKey: cameraPermissionTitleLabel,
    messageJsonKey: cameraPermissionMessageLabel,
    neverAskKey: SessionManager.keyPermissionCameraHidePromptPermanently,
    onGranted: onGranted,
  );

  static Future<void> _request(
    BuildContext context, {
    required Permission permission,
    required String titleJsonKey,
    required String messageJsonKey,
    required String neverAskKey,
    required VoidCallback onGranted,
  }) async {
    PermissionStatus status = await permission.status;

    // A plain denial can still be asked about; only iOS turns the second denial
    // into a permanent one, and `request()` reports that back.
    if (status.isDenied || status.isRestricted || status.isLimited) {
      status = await permission.request();
    }

    if (status.isGranted) {
      onGranted();
      return;
    }

    if (!status.isPermanentlyDenied) return;
    // Asked not to be asked again — honour it silently.
    if (Constant.session.getBoolData(neverAskKey)) return;
    if (!context.mounted) return;

    final bool? openSettings = await showModalBottomSheet<bool>(
      context: context,
      builder: (BuildContext _) => Wrap(
        children: <Widget>[
          PermissionHandlerBottomSheet(
            titleJsonKey: titleJsonKey,
            messageJsonKey: messageJsonKey,
            sessionKeyForAskNeverShowAgain: neverAskKey,
          ),
        ],
      ),
    );

    if (openSettings == true) openAppSettings();
  }
}
