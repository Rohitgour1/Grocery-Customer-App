import 'package:project/helper/utils/generalImports.dart';

class ExpandableText extends StatefulWidget {
  final String text;
  final double max;
  final Color color;

  const ExpandableText({
    Key? key,
    required this.text,
    required this.max,
    required this.color,
  }) : super(key: key);

  @override
  _ExpandableTextState createState() => _ExpandableTextState();
}

class _ExpandableTextState extends State<ExpandableText> {
  TextPainter? textPainter;
  bool isOpen = false;

  /// RichText does not inherit DefaultTextStyle, so every span below has to
  /// name its own style — a bare TextStyle here falls back to the platform
  /// font instead of the app one. Body spans use bodyMedium to match the
  /// short-review branch in [getRatingReviewItem], which renders the same text
  /// through CustomTextLabel.
  @override
  Widget build(BuildContext context) {
    return isOpen
        ? SizedBox(
            child: Align(
              alignment: Alignment.centerLeft,
              child: RichText(
                textAlign: TextAlign.start,
                text: TextSpan(
                  children: [
                    TextSpan(
                      text: widget.text,
                      style: AppTypography.bodyMedium.copyWith(
                        color: widget.color,
                      ),
                    ),
                    WidgetSpan(
                      child: InkWell(
                        onTap: () {
                          setState(() {
                            isOpen = !isOpen;
                          });
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            border: BorderDirectional(
                              bottom: BorderSide(
                                color: context.colors.foregroundPrimary,
                              ),
                            ),
                          ),
                          child: CustomTextLabel(
                            jsonKey: readLessLabel,
                            style: AppTypography.titleSmall.copyWith(
                              color: context.colors.foregroundPrimary,
                            ),
                          ),
                        ),
                      ),
                      style: AppTypography.bodyMedium.copyWith(
                        color: context.colors.foregroundPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
        : Align(
            alignment: Alignment.centerLeft,
            child: RichText(
              textAlign: TextAlign.start,
              maxLines: 2,
              text: TextSpan(
                children: [
                  TextSpan(
                    text:
                        widget.text.substring(
                          0,
                          int.parse(
                            "${(widget.text.length * widget.max).toInt()}",
                          ),
                        ) +
                        "...",
                    style: AppTypography.bodyMedium.copyWith(
                      color: widget.color,
                    ),
                  ),
                  WidgetSpan(
                    child: InkWell(
                      mouseCursor: SystemMouseCursors.click,
                      onTap: () {
                        setState(() {
                          isOpen = !isOpen;
                        });
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          border: BorderDirectional(
                            bottom: BorderSide(
                              color: context.colors.foregroundPrimary,
                            ),
                          ),
                        ),
                        child: CustomTextLabel(
                          jsonKey: readMoreLabel,
                          style: AppTypography.titleSmall.copyWith(
                            color: context.colors.foregroundPrimary,
                          ),
                        ),
                      ),
                    ),
                    style: AppTypography.bodyMedium.copyWith(
                      color: context.colors.foregroundPrimary,
                    ),
                  ),
                ],
              ),
            ),
          );
  }
}
