import 'package:project/helper/utils/generalImports.dart';
import 'package:project/models/blog.dart';

import 'package:quill_html_editor/quill_html_editor.dart';

class BlogDetailScreen extends StatefulWidget {
  final Blog? blog;

  const BlogDetailScreen({Key? key, this.blog}) : super(key: key);

  @override
  State<BlogDetailScreen> createState() => _BlogDetailScreenState();
}

class _BlogDetailScreenState extends State<BlogDetailScreen> {
  late QuillEditorController quillEditorController;

  @override
  void initState() {
    quillEditorController = QuillEditorController();
    super.initState();
  }

  @override
  void dispose() {
    quillEditorController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    String htmlContent = widget.blog!.translations?.description ?? "";

    return Scaffold(
      appBar: getAppBar(
        title: CustomTextLabel(
          jsonKey: blogDetailLabel,
          style: TextStyle(color: context.colors.foregroundPrimary),
        ),
        context: context,
      ),
      /* floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.pushNamed(
            context,
            productListScreen,
            arguments: ["blog", widget.blog!.id.toString(), widget.blog!.name],
          );
        },
        icon: Icon(Icons.add_shopping_cart),
        label: CustomTextLabel(jsonKey: exploreProductsLabel,
          style: TextStyle(color: Colors.white),
        ),
      ), */
      body: Padding(
        padding: EdgeInsetsDirectional.only(top: 10, bottom: 10),
        child: ListView(
          children: [
            Padding(
              padding: EdgeInsetsDirectional.only(start: 10, end: 10),
              child: CustomTextLabel(
                text: widget.blog!.translations?.title ?? "",
                style: AppTypography.titleMedium.copyWith(
                  color: context.colors.foregroundPrimary,
                ),
              ),
            ),
            Padding(
              padding: EdgeInsetsDirectional.only(start: 10, end: 10),
              child: CustomTextLabel(
                text: widget.blog!.translations?.shortDescription ?? "",
                style: AppTypography.bodyMedium.copyWith(
                  color: context.colors.foregroundPrimary,
                ),
              ),
            ),
            Padding(
              padding: EdgeInsetsDirectional.only(
                top: 10,
                bottom: 10,
                start: 10,
                end: 10,
              ),
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    clipBehavior: Clip.antiAliasWithSaveLayer,
                    child: setNetworkImg(
                      boxFit: BoxFit.cover,
                      image: widget.blog!.imageUrl ?? "",
                      height: context.height / 3.5,
                      width: context.width,
                    ),
                  ),
                  // Category Badge
                  PositionedDirectional(
                    bottom: 12,
                    end: 12,
                    child: Container(
                      padding: EdgeInsetsDirectional.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: DesignConfig.boxDecoration(
                        Theme.of(context).cardColor,
                        8,
                      ),
                      child: CustomTextLabel(
                        text: widget.blog!.category!.translations?.name ?? "",
                        style: AppTypography.bodySmall.copyWith(
                          color: context.colors.foregroundPrimary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Published Date and Read Time Cards
            Container(
              padding: EdgeInsetsDirectional.only(
                top: 8,
                start: 8,
                bottom: 8,
                end: 8,
              ),
              margin: EdgeInsetsDirectional.only(start: 10, end: 10),
              decoration: DesignConfig.boxDecoration(
                Theme.of(context).cardColor,
                8,
                isboarder: true,
                bordercolor: context.colors.foregroundTertiary.withValues(
                  alpha: 0.25,
                ),
              ),
              child: Row(
                children: [
                  // Published Date Card
                  Expanded(
                    child: Column(
                      crossAxisAlignment: .start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.calendar_today_outlined,
                              size: 16,
                              color: context.colors.foregroundTertiary,
                            ),
                            SizedBox(width: 8),
                            Flexible(
                              child: CustomTextLabel(
                                jsonKey: publishDateLabel,
                                style: AppTypography.bodySmall.copyWith(
                                  color: context.colors.foregroundTertiary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 4),
                        Row(
                          children: [
                            SizedBox(width: 16),
                            SizedBox(width: 8),
                            Expanded(
                              child: CustomTextLabel(
                                text: widget.blog!.createdAt!
                                    .toString() /* .formatEstimateDateForBlogs() */,
                                style: AppTypography.labelLarge.copyWith(
                                  color: context.colors.foregroundPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 12),
                  Container(
                    height: context.height / 20,
                    width: 1,
                    color: context.colors.foregroundTertiary.withValues(
                      alpha: 0.2,
                    ),
                  ),
                  SizedBox(width: 12),
                  // Read Time Card
                  Expanded(
                    child: Column(
                      crossAxisAlignment: .start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.access_time_outlined,
                              size: 16,
                              color: context.colors.foregroundTertiary,
                            ),
                            SizedBox(width: 8),
                            Flexible(
                              child: CustomTextLabel(
                                jsonKey: readTimeLabel,
                                style: AppTypography.bodySmall.copyWith(
                                  color: context.colors.foregroundTertiary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 4),
                        Row(
                          children: [
                            SizedBox(width: 16),
                            SizedBox(width: 8),
                            CustomTextLabel(
                              text: "${widget.blog!.readTime!}",
                              style: AppTypography.labelLarge.copyWith(
                                color: context.colors.foregroundPrimary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Container(
              color: Theme.of(context).cardColor,
              margin: EdgeInsetsDirectional.only(top: 10),
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 10,
                bottom: 10,
              ),
              child: _getHtmlContainer(htmlContent),
            ),
          ],
        ),
      ),
    );
  }

  Widget _getHtmlContainer(String htmlContent) {
    return RepaintBoundary(
      child: QuillHtmlEditor(
        text: htmlContent,
        hintText: getTranslatedValue(context, descriptionGoesHereLabel),
        isEnabled: false,
        ensureVisible: false,
        minHeight: 10,
        autoFocus: false,
        textStyle: TextStyle(color: context.colors.foregroundPrimary),
        hintTextStyle: TextStyle(color: context.colors.foregroundTertiary),
        hintTextAlign: TextAlign.start,
        padding: EdgeInsets.zero,
        hintTextPadding: const EdgeInsets.only(left: 20),
        backgroundColor: Theme.of(context).cardColor,
        inputAction: InputAction.newline,
        loadingBuilder: (context) {
          return Center(
            child: CircularProgressIndicator(
              color: context.colors.brandBackgroundDefault,
            ),
          );
        },
        controller: quillEditorController,
      ),
    );
  }
}
