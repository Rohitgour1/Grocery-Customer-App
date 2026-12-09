import 'package:project/helper/utils/generalImports.dart';

/// Offers & Discounts — one offer card (Figma node 627:8191).
///
/// Shaped like a physical coupon: artwork, headline and code up top, the
/// apply/remove action on the right, a perforated dashed seam, then the terms as
/// bullets on the stub below. The term fields are optional on [PromoCodeData] —
/// the API does not return them yet, so a card without them shows fewer bullets
/// and drops the perforation.
///
/// The cutouts are real holes in the shape rather than painted circles, so
/// whatever the card sits on shows through. That needs deterministic geometry,
/// which is why [_topHeight] is fixed: the notch centre and the dashed line are
/// derived from the same constants and cannot drift apart.
class PromoCodeOfferCard extends StatelessWidget {
  final PromoCodeData promoCode;

  /// True when this is the coupon currently on the order.
  final bool applied;

  /// Cart subtotal, used to explain a disabled Apply button as a shortfall
  /// against the coupon's minimum order amount.
  final double subTotal;

  final VoidCallback onApply;
  final VoidCallback onRemove;

  const PromoCodeOfferCard({
    super.key,
    required this.promoCode,
    required this.applied,
    required this.subTotal,
    required this.onApply,
    required this.onRemove,
  });

  /// Corner radius of the ticket.
  static const double _corner = 20;

  /// Padding around both sections.
  static const double _padding = 16;

  /// Height of the top section. Fixed so the seam lands in a known place; the
  /// row inside is centred and its text ellipsises rather than growing.
  static const double _topHeight = 44;

  /// Band the dashed seam lives in — half above the line, half below.
  static const double _seamBand = 28;

  /// Half the perforation. The full circle straddles each edge, so 10 shows as a
  /// 20pt semicircle.
  static const double _notchRadius = 10;

  /// Distance from the top of the card to the centre of the perforation. Shared
  /// by the clipper and the dashed line so they cannot disagree.
  static const double _seamCentre = _padding + _topHeight + _seamBand / 2;

  bool get _isApplicable => promoCode.isApplicable == "1";

  /// The code line doubles as a copy action, for shoppers who want to paste it
  /// somewhere else rather than tap Apply.
  void _copyCode(BuildContext context) {
    Clipboard.setData(ClipboardData(text: promoCode.promoCode));
    showMessage(
      context,
      getTranslatedValue(context, promoCodeCopiedLabel),
      MessageType.success,
    );
  }

  Widget _action(BuildContext context) {
    if (applied) {
      return GestureDetector(
        onTap: onRemove,
        child: CustomTextLabel(
          jsonKey: removeLabel,
          style: AppTypography.labelLarge.copyWith(
            color: context.colors.foregroundPrimary,
            decoration: TextDecoration.underline,
            decorationColor: context.colors.foregroundPrimary,
          ),
        ),
      );
    }

    return PrimaryButton.small(
      jsonKey: applyLabel,
      enabled: _isApplicable,
      onTap: onApply,
    );
  }

  Widget _topSection(BuildContext context) {
    return SizedBox(
      height: _topHeight,
      child: Row(
        spacing: 16,
        children: [
          Expanded(
            child: Row(
              spacing: 12,
              children: [
                Container(
                  height: 40,
                  width: 40,
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: context.colors.surfaceSubtle,
                    border: Border.all(color: context.colors.borderSubtle),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: PromoArtwork(imageUrl: promoCode.imageUrl, size: 28),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    spacing: 4,
                    children: [
                      CustomTextLabel(
                        text:
                            promoCode.translations?.message ??
                            promoCode.message,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.labelLargeProminent.copyWith(
                          color: context.colors.foregroundPrimary,
                        ),
                      ),
                      GestureDetector(
                        // Whole line is the copy target, not just the code —
                        // the code alone is a few characters wide.
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _copyCode(context),
                        child: RichText(
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          text: TextSpan(
                            style: AppTypography.labelMedium.copyWith(
                              color: context.colors.foregroundSecondary,
                            ),
                            children: [
                              TextSpan(
                                text:
                                    "${getTranslatedValue(context, useCodeLabel)} - ",
                              ),
                              TextSpan(
                                text: promoCode.promoCode,
                                style: AppTypography.labelMedium.copyWith(
                                  color: context.colors.brandBackgroundDefault,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          _action(context),
        ],
      ),
    );
  }

  /// Full-bleed dashed seam. Inset by the notch radius on both sides so the
  /// dashes start where the cutouts end.
  Widget _seam(BuildContext context) {
    return SizedBox(
      height: _seamBand,
      width: double.maxFinite,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: _notchRadius + 4),
        child: CustomPaint(
          painter: _DashedSeamPainter(color: context.colors.borderStrong),
        ),
      ),
    );
  }

  /// Why Apply is disabled, as the first line of the stub. Only rendered when
  /// the cart is genuinely under the coupon's minimum — [PromoCodeData.isApplicable]
  /// also covers expiry and usage caps, and guessing a number for those would be
  /// wrong. Warning-coloured so it reads as the blocker, not another term.
  Widget? _shortfallNotice(BuildContext context) {
    if (_isApplicable || applied) return null;
    final double? shortfall = promoCode.shortfallFrom(subTotal);
    if (shortfall == null) return null;

    return _bullet(
      context,
      getTranslatedValue(
        context,
        promoCodeShortfallLabel,
      ).replaceAll("{amount}", shortfall.toString().currency),
      null,
      color: context.colors.statusWarningDefault,
    );
  }

  /// One term line. [value] is null for a line that is already a full sentence,
  /// which skips the "label - value" join.
  Widget _bullet(
    BuildContext context,
    String label,
    String? value, {
    Color? color,
  }) {
    final TextStyle style = AppTypography.labelMedium.copyWith(
      color: color ?? context.colors.foregroundSecondary,
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(start: 4, end: 8),
          child: CustomTextLabel(text: "•", style: style),
        ),
        Expanded(
          child: CustomTextLabel(
            text: value == null ? label : "$label - $value",
            softWrap: true,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: style,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final Widget? shortfall = _shortfallNotice(context);

    final List<Widget> terms = [
      // First, so the reason the button is dead is the first thing read.
      if (shortfall != null) shortfall,
      if (promoCode.availableTill != null)
        _bullet(
          context,
          getTranslatedValue(context, availableTillLabel),
          promoCode.availableTill!,
        ),
      if (promoCode.minOrderAmount != null)
        _bullet(
          context,
          getTranslatedValue(context, minOrderAmountLabel),
          promoCode.minOrderAmount!.currency,
        ),
      if (promoCode.maxOrderAmount != null)
        _bullet(
          context,
          getTranslatedValue(context, maxOrderAmountLabel),
          promoCode.maxOrderAmount!.currency,
        ),
    ];

    // Nothing below the seam means nothing to perforate — a ticket with a blank
    // stub reads as broken, so it falls back to a plain rounded card. Happens
    // whenever the API omits every term field.
    final bool perforated = terms.isNotEmpty;

    return PhysicalShape(
      // Fill, clip and shadow in one pass, all following the ticket outline.
      clipper: _CouponClipper(
        corner: _corner,
        notchRadius: _notchRadius,
        seamCentre: perforated ? _seamCentre : null,
      ),
      color: context.colors.surfaceDefault,
      shadowColor: context.colors.foregroundPrimary.withValues(alpha: 0.10),
      elevation: 3,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              _padding,
              _padding,
              _padding,
              perforated ? 0 : _padding,
            ),
            child: _topSection(context),
          ),
          if (perforated) ...[
            _seam(context),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                _padding,
                0,
                _padding,
                _padding,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                spacing: 6,
                children: terms,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Rounded body with a circle subtracted from each side edge at the seam.
///
/// Built by hand rather than with `Path.combine` so the outline stays a single
/// closed contour — [PhysicalShape] casts its own shadow from it, and a
/// multi-contour path would shadow the cutouts as well as the body.
class _CouponClipper extends CustomClipper<Path> {
  final double corner;
  final double notchRadius;

  /// Distance from the top to the perforation centre, or null for a card with no
  /// stub — then the outline is a plain rounded rect.
  final double? seamCentre;

  const _CouponClipper({
    required this.corner,
    required this.notchRadius,
    required this.seamCentre,
  });

  @override
  Path getClip(Size size) {
    final double w = size.width;
    final double h = size.height;
    final Radius cornerRadius = Radius.circular(corner);
    final Radius notch = Radius.circular(notchRadius);

    if (seamCentre == null) {
      return Path()
        ..addRRect(RRect.fromRectAndRadius(Offset.zero & size, cornerRadius));
    }

    // Guard against a card too short to hold the notch between its corner arcs,
    // which would tear the outline.
    final double seam = seamCentre!.clamp(
      corner + notchRadius,
      h - corner - notchRadius,
    );

    return Path()
      ..moveTo(corner, 0)
      ..lineTo(w - corner, 0)
      ..arcToPoint(Offset(w, corner), radius: cornerRadius)
      ..lineTo(w, seam - notchRadius)
      // clockwise: false bulges the arc into the card, cutting the notch out
      // instead of adding a bump.
      ..arcToPoint(
        Offset(w, seam + notchRadius),
        radius: notch,
        clockwise: false,
      )
      ..lineTo(w, h - corner)
      ..arcToPoint(Offset(w - corner, h), radius: cornerRadius)
      ..lineTo(corner, h)
      ..arcToPoint(Offset(0, h - corner), radius: cornerRadius)
      ..lineTo(0, seam + notchRadius)
      ..arcToPoint(
        Offset(0, seam - notchRadius),
        radius: notch,
        clockwise: false,
      )
      ..lineTo(0, corner)
      ..arcToPoint(Offset(corner, 0), radius: cornerRadius)
      ..close();
  }

  @override
  bool shouldReclip(_CouponClipper oldClipper) {
    return oldClipper.corner != corner ||
        oldClipper.notchRadius != notchRadius ||
        oldClipper.seamCentre != seamCentre;
  }
}

/// The perforation line. Rounded caps so the dashes read as stitching rather
/// than ticks, and the last dash is trimmed instead of overshooting the edge.
class _DashedSeamPainter extends CustomPainter {
  final Color color;

  const _DashedSeamPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    const double dash = 6;
    const double gap = 5;

    final Paint paint = Paint()
      ..color = color
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;

    final double y = size.height / 2;
    double x = 0;
    while (x < size.width) {
      final double end = min(x + dash, size.width);
      canvas.drawLine(Offset(x, y), Offset(end, y), paint);
      x = end + gap;
    }
  }

  @override
  bool shouldRepaint(_DashedSeamPainter oldDelegate) =>
      oldDelegate.color != color;
}
