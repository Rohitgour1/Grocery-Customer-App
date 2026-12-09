import 'package:flutter_html/flutter_html.dart';
import 'package:html/dom.dart' as html_dom;
import 'package:project/helper/utils/generalImports.dart';

/// Product detail — "Product Overview" (Figma node 138:2874).
///
/// The description arrives as admin-authored HTML, so it renders through [Html]
/// rather than a text style. `img` tags are widened to the column; everything
/// else inherits the secondary foreground.
class ProductOverviewSection extends StatelessWidget {
  final ProductData product;

  const ProductOverviewSection({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    final String description = product.translations.description ?? "";
    if (description.isEmpty || description == "null") {
      return const SizedBox.shrink();
    }

    return Container(
      color: context.colors.surfaceDefault,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          const DetailsSectionHeading(jsonKey: productOverviewLabel),
          RepaintBoundary(child: _buildHtml(context, description)),
        ],
      ),
    );
  }

  /// Renders `<table>` as a plain column of rows.
  ///
  /// `flutter_html` 3.x has no table support of its own, and the
  /// `flutter_html_table` extension sizes columns with
  /// `IntrinsicContentTrackSize` — the cell's text measured *unwrapped* — so
  /// these descriptions overflowed the row by 254px and 165px on a phone.
  /// Feeding it percentage tracks via `<col>` instead collapsed every column
  /// to a single character. Laying the rows out directly is the one approach
  /// whose width behaviour is predictable here: [Expanded] splits the row by
  /// the declared percentages and the text simply wraps.
  ///
  /// Deliberately does not handle `rowspan`/`colspan`; nothing in these
  /// descriptions uses them, and a wrong guess there is worse than none.
  Widget _buildTable(ExtensionContext extContext, BuildContext context) {
    final List<html_dom.Element> rows = <html_dom.Element>[];
    for (final html_dom.Element child in extContext.elementChildren) {
      final String name = child.localName?.toLowerCase() ?? "";
      // The parser wraps loose <tr> in a <tbody>, so both shapes reach here.
      if (name == "tbody" || name == "thead" || name == "tfoot") {
        rows.addAll(
          child.children.where((e) => e.localName?.toLowerCase() == "tr"),
        );
      } else if (name == "tr") {
        rows.add(child);
      }
    }
    if (rows.isEmpty) return const SizedBox.shrink();

    // Column split comes from the first row; cells that declare no width share
    // whatever the declared ones leave behind.
    final List<html_dom.Element> firstCells = _cellsOf(rows.first);
    final List<double?> declared = firstCells
        .map((c) => _percentWidth(c.attributes["style"] ?? ""))
        .toList();
    final double claimed = declared.whereType<double>().fold(
      0.0,
      (double a, double b) => a + b,
    );
    final int unset = declared.where((double? d) => d == null).length;
    final double each = unset == 0 ? 0 : (100 - claimed) / unset;
    final List<double> widths = declared.map((double? d) => d ?? each).toList();

    final Color border = context.colors.borderSubtle;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: rows.map((html_dom.Element row) {
        final List<html_dom.Element> cells = _cellsOf(row);
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: List.generate(cells.length, (int i) {
              // Percentages are fractional, and Expanded needs whole numbers —
              // scale up rather than round, so 33.33/33.33/33.33 stays even.
              final int flex = i < widths.length
                  ? (widths[i] * 100).round().clamp(1, 1 << 20)
                  : 100;
              return Expanded(
                flex: flex,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: _backgroundOf(cells[i].attributes["style"] ?? ""),
                    border: Border.all(color: border),
                  ),
                  child: Html(
                    data: cells[i].innerHtml,
                    style: _htmlStyles(context),
                  ),
                ),
              );
            }),
          ),
        );
      }).toList(),
    );
  }

  static List<html_dom.Element> _cellsOf(html_dom.Element row) => row.children
      .where(
        (e) =>
            e.localName?.toLowerCase() == "td" ||
            e.localName?.toLowerCase() == "th",
      )
      .toList();

  static double? _percentWidth(String style) {
    final Match? m = RegExp(
      r'width\s*:\s*([\d.]+)\s*%',
      caseSensitive: false,
    ).firstMatch(style);
    return m == null ? null : double.tryParse(m[1]!);
  }

  /// The label column of the Specifications table carries `background:#f7f7f7`,
  /// which is what separates it from the value column on the web.
  static Color? _backgroundOf(String style) {
    final Match? m = RegExp(
      r'background(?:-color)?\s*:\s*#([0-9a-f]{6})',
      caseSensitive: false,
    ).firstMatch(style);
    if (m == null) return null;
    final int? value = int.tryParse(m[1]!, radix: 16);
    return value == null ? null : Color(0xFF000000 | value);
  }

  Map<String, Style> _htmlStyles(BuildContext context) => {
    "body": Style(margin: Margins.zero, padding: HtmlPaddings.zero),
    "p": Style(margin: Margins.zero),
    "img": Style(width: Width(double.infinity), height: Height.auto()),
    "*": Style(
      color: context.colors.foregroundSecondary,
      fontSize: FontSize(AppTypography.bodyMedium.fontSize!),
    ),
  };

  Widget _buildHtml(BuildContext context, String description) {
    return Html(
      data: description,
      // Strip the tag margins Html adds by default so spacing comes from the
      // section's own 12pt rhythm.
      style: _htmlStyles(context),
      extensions: [
        TagExtension(
          tagsToExtend: {"table"},
          builder: (extContext) => _buildTable(extContext, context),
        ),
        TagExtension(
          tagsToExtend: {"img"},
          builder: (context) {
            final src = context.attributes['src'] ?? "";
            return Image.network(
              src,
              width: double.infinity,
              fit: BoxFit.contain,
            );
          },
        ),
      ],
    );
  }
}
