import 'package:project/helper/utils/generalImports.dart';

/// Picking + validating prescription files, shared by every place that can
/// attach one (the cart's prescription card and the "Add Prescription" sheet).
///
/// These are client-side pre-checks that fail fast before a multipart upload;
/// the API validates the same rules. Keep the limits in sync with the backend.
class PrescriptionImagePicker {
  const PrescriptionImagePicker._();

  static const int maxFileBytes = 5 * 1024 * 1024; // 5 MB per file
  static const int maxGroupTotalBytes = 5 * 1024 * 1024; // 5 MB per group
  static const int maxImagesPerGroup = 5; // images per prescription group
  static const List<String> allowedExtensions = [
    'jpg',
    'jpeg',
    'png',
    'webp',
    'pdf',
  ];

  /// Sum of the given files' sizes, for the per-group total cap.
  static Future<int> totalBytes(List<File> files) async {
    int sum = 0;
    for (final File f in files) {
      sum += await f.length();
    }
    return sum;
  }

  /// Opens the system picker capped at [limit] files and drops anything with a
  /// disallowed extension or over [maxFileBytes], telling the shopper why.
  static Future<List<File>> pick(
    BuildContext context, {
    required int limit,
  }) async {
    final List<XFile> picked = await ImagePicker().pickMultiImage(limit: limit);

    final List<File> valid = [];
    bool rejectedFormat = false;
    bool rejectedSize = false;

    for (final XFile x in picked) {
      final String ext = x.path.split('.').last.toLowerCase();
      if (!allowedExtensions.contains(ext)) {
        rejectedFormat = true;
        continue;
      }
      if (await x.length() > maxFileBytes) {
        rejectedSize = true;
        continue;
      }
      valid.add(File(x.path));
    }

    // Surface why some files were dropped (one message per reason).
    if (context.mounted && rejectedFormat) {
      showMessage(
        context,
        "Allowed formats: JPG, JPEG, PNG, WEBP, PDF.",
        MessageType.warning,
      );
    }
    if (context.mounted && rejectedSize) {
      showMessage(
        context,
        "Each prescription file must be less than 5MB.",
        MessageType.warning,
      );
    }

    return valid;
  }

  /// Picks images for a brand-new group. Returns an empty list when the pick
  /// was cancelled or refused — the caller then does nothing.
  static Future<List<File>> pickForNewGroup(BuildContext context) async {
    final List<File> imgs = await pick(context, limit: maxImagesPerGroup);
    if (imgs.isEmpty) return [];

    // Some OEM photo pickers ignore the picker's own `limit`, so the cap is
    // enforced again here — and the whole selection is refused rather than
    // silently trimmed, so the shopper picks deliberately.
    if (imgs.length > maxImagesPerGroup) {
      if (context.mounted) {
        showMessage(
          context,
          "You can select up to $maxImagesPerGroup images per prescription group. You selected ${imgs.length}.",
          MessageType.warning,
        );
      }
      return [];
    }
    if (await totalBytes(imgs) > maxGroupTotalBytes) {
      if (context.mounted) {
        showMessage(
          context,
          "Total prescription images must be under 5MB per group.",
          MessageType.warning,
        );
      }
      return [];
    }
    return imgs;
  }

  /// Picks images to add to an existing group, leaving room for what it holds.
  static Future<List<File>> pickForExistingGroup(
    BuildContext context,
    List<File> existing,
  ) async {
    final int room = maxImagesPerGroup - existing.length;
    if (room <= 0) {
      showMessage(
        context,
        "Maximum $maxImagesPerGroup images are allowed per prescription group.",
        MessageType.warning,
      );
      return [];
    }

    final List<File> imgs = await pick(context, limit: room);
    if (imgs.isEmpty) return [];
    if (imgs.length > room) {
      if (context.mounted) {
        showMessage(
          context,
          "You can add up to $room more image(s) to this group (max $maxImagesPerGroup).",
          MessageType.warning,
        );
      }
      return [];
    }

    final int existingBytes = await totalBytes(existing);
    final int incomingBytes = await totalBytes(imgs);
    if (existingBytes + incomingBytes > maxGroupTotalBytes) {
      if (context.mounted) {
        showMessage(
          context,
          "Total prescription images must be under 5MB per group.",
          MessageType.warning,
        );
      }
      return [];
    }
    return imgs;
  }
}
