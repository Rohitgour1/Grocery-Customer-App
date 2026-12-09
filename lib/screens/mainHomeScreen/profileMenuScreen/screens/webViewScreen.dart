import 'package:project/helper/utils/generalImports.dart';

import 'package:quill_html_editor/quill_html_editor.dart';

class WebViewScreen extends StatefulWidget {
  final String dataFor;

  const WebViewScreen({Key? key, required this.dataFor}) : super(key: key);

  @override
  State<WebViewScreen> createState() => _WebViewScreenState();
}

class _WebViewScreenState extends State<WebViewScreen> {
  bool privacyPolicyExpanded = false;
  bool returnExchangePolicyExpanded = false;
  bool shippingPolicyExpanded = false;
  bool cancellationPolicyExpanded = false;
  // Each QuillHtmlEditor needs its OWN controller. QuillHtmlEditor keys its
  // internal GlobalKey<QuillHtmlEditorState> to the controller, so sharing one
  // controller across the 4 always-mounted policy editors (ExpansionTile keeps
  // its children in the tree even when collapsed) throws "Multiple widgets used
  // the same GlobalKey".
  late QuillEditorController privacyPolicyController;
  late QuillEditorController returnExchangePolicyController;
  late QuillEditorController shippingPolicyController;
  late QuillEditorController cancellationPolicyController;
  late QuillEditorController quillEditorController;

  // One expansion controller per policy tile so opening one can auto-close the
  // others (single-open accordion). Kept separate from the Quill controllers.
  final ExpansibleController privacyTileController = ExpansibleController();
  final ExpansibleController returnExchangeTileController =
      ExpansibleController();
  final ExpansibleController shippingTileController = ExpansibleController();
  final ExpansibleController cancellationTileController =
      ExpansibleController();

  bool _isLoading = true;

  /// Collapse every policy tile except the one that just opened.
  void _keepOnlyOneOpen(ExpansibleController opened) {
    for (final c in [
      privacyTileController,
      returnExchangeTileController,
      shippingTileController,
      cancellationTileController,
    ]) {
      if (c != opened && c.isExpanded) c.collapse();
    }
  }

  @override
  void initState() {
    privacyPolicyController = QuillEditorController();
    returnExchangePolicyController = QuillEditorController();
    shippingPolicyController = QuillEditorController();
    cancellationPolicyController = QuillEditorController();
    quillEditorController = QuillEditorController();
    super.initState();
    // Delay to allow the widget to build before showing content
    Future.delayed(Duration(milliseconds: 300), () {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    String htmlContent = "";
    if (widget.dataFor == getTranslatedValue(context, contactUsLabel)) {
      htmlContent = Constant.contactUs;
    } else if (widget.dataFor == getTranslatedValue(context, aboutUsLabel)) {
      htmlContent = Constant.aboutUs;
    } else if (widget.dataFor ==
        getTranslatedValue(context, termsAndConditionsLabel)) {
      htmlContent = Constant.termsConditions;
    } else if (widget.dataFor ==
        getTranslatedValue(context, privacyPolicyLabel)) {
      htmlContent = Constant.privacyPolicy;
    }

    return Scaffold(
      appBar: getAppBar(
        title: CustomTextLabel(
          text: widget.dataFor,
          style: TextStyle(color: context.colors.foregroundPrimary),
        ),
        context: context,
      ),
      body: _isLoading
          ? Center(
              child: CircularProgressIndicator(
                color: context.colors.brandBackgroundDefault,
              ),
            )
          : SingleChildScrollView(
              child:
                  widget.dataFor == getTranslatedValue(context, policiesLabel)
                  ? Column(
                      children: [
                        Container(
                          margin: EdgeInsetsDirectional.only(
                            start: 10,
                            end: 10,
                            bottom: 10,
                            top: 10,
                          ),
                          decoration: DesignConfig.boxDecoration(
                            Theme.of(context).cardColor,
                            10,
                          ),
                          child: ExpansionTile(
                            collapsedShape: ShapeBorder.lerp(
                              InputBorder.none,
                              InputBorder.none,
                              0,
                            ),
                            shape: ShapeBorder.lerp(
                              InputBorder.none,
                              InputBorder.none,
                              0,
                            ),
                            controller: privacyTileController,
                            initiallyExpanded: privacyPolicyExpanded,
                            onExpansionChanged: (bool expanded) {
                              setState(() => privacyPolicyExpanded = expanded);
                              if (expanded) {
                                _keepOnlyOneOpen(privacyTileController);
                              }
                            },
                            title: CustomTextLabel(
                              jsonKey: privacyPolicyLabel,
                              style: TextStyle(
                                color: context.colors.foregroundPrimary,
                              ),
                            ),
                            trailing: Icon(
                              privacyPolicyExpanded ? Icons.remove : Icons.add,
                              color: context.colors.foregroundPrimary,
                            ),
                            children: [
                              Padding(
                                padding: EdgeInsetsDirectional.only(
                                  start: Constant.size30,
                                  top: Constant.size5,
                                  bottom: Constant.size10,
                                  end: Constant.size10,
                                ),
                                child: _getHtmlContainer(
                                  Constant.privacyPolicy,
                                  privacyPolicyController,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          margin: EdgeInsetsDirectional.only(
                            start: 10,
                            end: 10,
                            bottom: 10,
                          ),
                          decoration: DesignConfig.boxDecoration(
                            Theme.of(context).cardColor,
                            10,
                          ),
                          child: ExpansionTile(
                            collapsedShape: ShapeBorder.lerp(
                              InputBorder.none,
                              InputBorder.none,
                              0,
                            ),
                            shape: ShapeBorder.lerp(
                              InputBorder.none,
                              InputBorder.none,
                              0,
                            ),
                            controller: returnExchangeTileController,
                            initiallyExpanded: returnExchangePolicyExpanded,
                            onExpansionChanged: (bool expanded) {
                              setState(
                                () => returnExchangePolicyExpanded = expanded,
                              );
                              if (expanded) {
                                _keepOnlyOneOpen(returnExchangeTileController);
                              }
                            },
                            title: CustomTextLabel(
                              jsonKey: returnAndExchangesPolicyLabel,
                              style: TextStyle(
                                color: context.colors.foregroundPrimary,
                              ),
                            ),
                            trailing: Icon(
                              returnExchangePolicyExpanded
                                  ? Icons.remove
                                  : Icons.add,
                              color: context.colors.foregroundPrimary,
                            ),
                            children: [
                              Padding(
                                padding: EdgeInsetsDirectional.only(
                                  start: Constant.size30,
                                  top: Constant.size5,
                                  bottom: Constant.size10,
                                  end: Constant.size10,
                                ),
                                child: _getHtmlContainer(
                                  Constant.returnAndExchangesPolicy,
                                  returnExchangePolicyController,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          margin: EdgeInsetsDirectional.only(
                            start: 10,
                            end: 10,
                            bottom: 10,
                          ),
                          decoration: DesignConfig.boxDecoration(
                            Theme.of(context).cardColor,
                            10,
                          ),
                          child: ExpansionTile(
                            collapsedShape: ShapeBorder.lerp(
                              InputBorder.none,
                              InputBorder.none,
                              0,
                            ),
                            shape: ShapeBorder.lerp(
                              InputBorder.none,
                              InputBorder.none,
                              0,
                            ),
                            controller: shippingTileController,
                            initiallyExpanded: shippingPolicyExpanded,
                            onExpansionChanged: (bool expanded) {
                              setState(() => shippingPolicyExpanded = expanded);
                              if (expanded) {
                                _keepOnlyOneOpen(shippingTileController);
                              }
                            },
                            title: CustomTextLabel(
                              jsonKey: shoppingPolicyLabel,
                              style: TextStyle(
                                color: context.colors.foregroundPrimary,
                              ),
                            ),
                            trailing: Icon(
                              shippingPolicyExpanded ? Icons.remove : Icons.add,
                              color: context.colors.foregroundPrimary,
                            ),
                            children: [
                              Padding(
                                padding: EdgeInsetsDirectional.only(
                                  start: Constant.size30,
                                  top: Constant.size5,
                                  bottom: Constant.size10,
                                  end: Constant.size10,
                                ),
                                child: _getHtmlContainer(
                                  Constant.shippingPolicy,
                                  shippingPolicyController,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          margin: EdgeInsetsDirectional.only(
                            start: 10,
                            end: 10,
                            bottom: 10,
                          ),
                          decoration: DesignConfig.boxDecoration(
                            Theme.of(context).cardColor,
                            10,
                          ),
                          child: ExpansionTile(
                            collapsedShape: ShapeBorder.lerp(
                              InputBorder.none,
                              InputBorder.none,
                              0,
                            ),
                            shape: ShapeBorder.lerp(
                              InputBorder.none,
                              InputBorder.none,
                              0,
                            ),
                            controller: cancellationTileController,
                            initiallyExpanded: cancellationPolicyExpanded,
                            onExpansionChanged: (bool expanded) {
                              setState(
                                () => cancellationPolicyExpanded = expanded,
                              );
                              if (expanded) {
                                _keepOnlyOneOpen(cancellationTileController);
                              }
                            },
                            title: CustomTextLabel(
                              jsonKey: cancellationPolicyLabel,
                              style: TextStyle(
                                color: context.colors.foregroundPrimary,
                              ),
                            ),
                            trailing: Icon(
                              cancellationPolicyExpanded
                                  ? Icons.remove
                                  : Icons.add,
                              color: context.colors.foregroundPrimary,
                            ),
                            children: [
                              Padding(
                                padding: EdgeInsetsDirectional.only(
                                  start: Constant.size30,
                                  top: Constant.size5,
                                  bottom: Constant.size10,
                                  end: Constant.size10,
                                ),
                                child: _getHtmlContainer(
                                  Constant.cancellationPolicy,
                                  cancellationPolicyController,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    )
                  : Padding(
                      padding: EdgeInsets.all(Constant.size10),
                      child: _getHtmlContainer(
                        htmlContent,
                        quillEditorController,
                      ),
                    ),
            ),
    );
  }

  Widget _getHtmlContainer(
    String htmlContent,
    QuillEditorController controller,
  ) {
    return QuillHtmlEditor(
      text: htmlContent,
      hintText: getTranslatedValue(context, descriptionGoesHereLabel),
      isEnabled: false,
      ensureVisible: false,
      minHeight: 10,
      autoFocus: false,
      textStyle: TextStyle(color: context.colors.foregroundPrimary),
      hintTextStyle: TextStyle(color: context.colors.foregroundTertiary),
      hintTextAlign: TextAlign.start,
      padding: const EdgeInsets.only(left: 10, top: 10, bottom: 10),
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
      controller: controller,
    );
  }
}
