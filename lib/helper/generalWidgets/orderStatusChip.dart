import 'package:project/helper/utils/generalImports.dart';

/// The four tones an order status can carry. Figma `1826:5285` models eight
/// status pills, but only four appearances between them — the colour says how
/// the order is doing, not which step it is on.
enum OrderStatusTone { success, information, warning, error }

/// Where each tone reads its colours. Kept on the enum rather than inside
/// [OrderStatusChip] because the return flow on the order detail screen paints
/// plain text in the same tones, and the two must not drift apart.
extension OrderStatusToneColors on OrderStatusTone {
  Color background(KigenColors colors) => switch (this) {
    OrderStatusTone.success => colors.statusSuccessBackground,
    OrderStatusTone.information => colors.statusInformationBackground,
    // Figma reads this off `Toast/Warning/Background`, which aliases straight
    // to `Status/Warning/Background` — same resolved colour, so the semantic
    // token is used for consistency with the other three tones.
    OrderStatusTone.warning => colors.statusWarningBackground,
    OrderStatusTone.error => colors.statusErrorBackground,
  };

  Color border(KigenColors colors) => switch (this) {
    OrderStatusTone.success => colors.statusSuccessBorder,
    OrderStatusTone.information => colors.statusInformationBorder,
    OrderStatusTone.warning => colors.statusWarningBorder,
    OrderStatusTone.error => colors.statusErrorBorder,
  };

  Color foreground(KigenColors colors) => switch (this) {
    // `Status/Success/Default`, not `/Foreground` like the other three. Figma
    // binds the success pill's text one stop lighter; reproduced as drawn
    // rather than normalised.
    OrderStatusTone.success => colors.statusSuccessDefault,
    OrderStatusTone.information => colors.statusInformationForeground,
    OrderStatusTone.warning => colors.statusWarningForeground,
    OrderStatusTone.error => colors.statusErrorForeground,
  };
}

/// Order status pill — Figma `1826:5285`.
///
/// Replaces the eleven-entry `orderStatusText` / `orderStatusBg` literal lists
/// that used to live in `AppPalette`. Those predate the token system: eleven
/// hand-picked hues, one per status code, none of them following the admin
/// palette and none of them defined for dark mode. The redesign collapses them
/// onto the four Kigen status families, so the pill now themes itself.
class OrderStatusChip extends StatelessWidget {
  const OrderStatusChip({super.key, required this.statusCode, this.label});

  /// `order.activeStatus`, 1–11. See [Constant.getOrderActiveStatusLabelFromCode].
  final String statusCode;

  /// Text to show. The server sends a display name on the order
  /// (`order_status_name`); pass it through rather than re-deriving it, so a
  /// status the app does not know about still reads correctly.
  final String? label;

  /// Which family a status code belongs to.
  ///
  /// Codes 1–8 are Figma's, taken from the variant names. Codes 9–11 are the
  /// self-pickup flow, which the design does not cover — mapped by analogy to
  /// their doorstep equivalents: pending mirrors Processed, ready mirrors Out
  /// for delivery, picked mirrors Delivered.
  static OrderStatusTone toneOf(String statusCode) {
    switch (statusCode.trim()) {
      case "1": // Payment pending
        return OrderStatusTone.warning;
      case "3": // Processed
      case "4": // Shipped
      case "9": // Self-pickup pending
        return OrderStatusTone.information;
      case "7": // Cancelled
      case "8": // Returned
        return OrderStatusTone.error;
      case "2": // Received
      case "5": // Out for delivery
      case "6": // Delivered
      case "10": // Self-pickup ready
      case "11": // Self-pickup picked
        return OrderStatusTone.success;
      default:
        // An unknown code is not an error state — the backend may add a step
        // before the app knows about it, and a neutral-looking pill is a
        // better guess than red.
        return OrderStatusTone.information;
    }
  }

  @override
  Widget build(BuildContext context) {
    final KigenColors colors = context.colors;
    final OrderStatusTone tone = toneOf(statusCode);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: tone.background(colors),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: tone.border(colors)),
      ),
      child: CustomTextLabel(
        text: label ?? "",
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: AppTypography.labelLarge.copyWith(
          color: tone.foreground(colors),
        ),
      ),
    );
  }
}
