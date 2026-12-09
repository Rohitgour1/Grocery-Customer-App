import 'package:project/helper/utils/generalImports.dart';

/// Home redesign - Top Section (header).
///
/// Pixel-perfect implementation of the Figma "Top Section" container:
/// module mode tabs (Groceries / Pharmacy), location row with a "Pro" badge,
/// and the search bar (input field + scanner action button).
///
/// The background is a solid `Brand/Background/Default` in both themes, read
/// off the token rather than a literal so it follows the admin's `/api/theme`
/// palette. There is no gradient anywhere in this design — see [_headerWash]
/// for the one thing that looks like one.
///
/// Module switching is backed by [ModuleProvider] (X-Module-Id header). One tab
/// per active module from `customer/modules`, each sized to its own label in a
/// horizontally scrolling row, so a third module widens the row instead of
/// squeezing the other two.
class HomeTopSection extends StatefulWidget {
  /// Shared with the page scroll view so the module tabs can collapse while the
  /// user scrolls the content down and reappear on scroll-up / at the top.
  final ScrollController scrollController;

  const HomeTopSection({super.key, required this.scrollController});

  @override
  State<HomeTopSection> createState() => _HomeTopSectionState();
}

/// The lift Figma puts on chips that sit directly on the brand header — the
/// inactive module tabs and the location pin.
///
/// Figma calls it a style named "Style Teal" and emits it as two stacked
/// `linear-gradient`s, but both have identical stops at 0% and 100%, so neither
/// is a gradient: it is the brand colour with a flat 16% white wash on top.
/// Since the chip already sits on that same brand colour, only the wash needs
/// drawing.
///
/// White in both modes, deliberately — it is a lightening pass over the header,
/// not a foreground colour, so it does not flip with the theme.
const Color _headerWash = Color(0x29FFFFFF); // white @ 16%

/// Figma `drop-shadow(0 12px 12px rgba(0,0,0,0.04))`, on the search field
/// (63:2182) and the location pin (63:2267).
///
/// Not the scanner button (63:2183), which carries the same fill and radius but
/// no shadow — matching it "for consistency" is the obvious wrong move here.
const List<BoxShadow> _headerChipShadow = <BoxShadow>[
  BoxShadow(color: Color(0x0A000000), blurRadius: 12, offset: Offset(0, 12)),
];

class _HomeTopSectionState extends State<HomeTopSection> {
  // Only the module tabs collapse on scroll; location + search stay pinned.
  bool _modulesVisible = true;

  @override
  void initState() {
    super.initState();
    widget.scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    widget.scrollController.removeListener(_onScroll);
    super.dispose();
  }

  void _onScroll() {
    if (!widget.scrollController.hasClients) return;
    // Show the module tabs only when the list is at the very top. Any scroll
    // away from the top hides them (scrolling back up does not reveal them —
    // the user must reach the top).
    final bool atTop = widget.scrollController.offset <= 0;
    if (atTop != _modulesVisible) {
      setState(() => _modulesVisible = atTop);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Rebuild when the user profile loads after login so the Pro badge appears
    // immediately (it sets keyIsSubscriptionPlans). Without this the header
    // only updated on a manual home refresh.
    context.watch<UserProfileProvider>();
    final double topInset = MediaQuery.of(context).padding.top;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          // Brand in both modes, per Figma 63:1547 — dark keeps the orange
          // header rather than flattening it into the page. The token already
          // carries the difference (primary500 light, the lighter primary400
          // dark, which is Figma's #ffad33), so there is no mode branch to make
          // here. This screen used to swap in a dark surface instead.
          color: context.colors.brandBackgroundDefault,
        ),
        // No horizontal inset here. The module tabs scroll, and any padding at
        // this level becomes the scroll viewport's edge — i.e. the line the row
        // is clipped at — so a tab scrolling past it was sliced 16pt in from
        // the screen edge. The tabs carry the inset as scroll padding instead;
        // the location and search rows re-add it themselves.
        // Figma 63:2164: the search row ends 16 clear of the header's bottom.
        padding: EdgeInsetsDirectional.only(top: topInset, bottom: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Collapses smoothly to zero height on scroll-down, expands back on
            // scroll-up / at top. Wraps the tabs + their spacer so no gap is
            // left behind when hidden.
            AnimatedSize(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeInOut,
              alignment: Alignment.topCenter,
              child: _modulesVisible
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [_buildModuleTabs(), getSizedBox(height: 12)],
                    )
                  : const SizedBox(width: double.infinity),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 16, end: 16),
              child: _buildLocationRow(context),
            ),
            getSizedBox(height: 12),
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 16, end: 16),
              child: _buildSearchRow(context),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Module mode tabs
  // ---------------------------------------------------------------------------
  Widget _buildModuleTabs() {
    final moduleProvider = context.watch<ModuleProvider>();
    // Already filtered to active modules by ModuleProvider, so a module the
    // admin disabled (e.g. Pharmacy) is absent and never gets a tab. Render one
    // tab per active module instead of hardcoding two — this is what stops the
    // app from showing/accessing a disabled module.
    final modules = moduleProvider.modules;
    final String activeId = moduleProvider.activeModuleId;

    // Nothing to switch between with 0/1 module: hide the tab row entirely.
    if (modules.length < 2) return const SizedBox.shrink();

    // Two tabs fit the width comfortably, so they share it. Three or more
    // scroll, each as wide as its own label: equal thirds on a 390pt screen
    // leave ~47pt for a label that needs ~76pt, truncating every name.
    final bool splitEvenly = modules.length == 2;

    // icon + name come from the API (imageUrl / translation name); the local
    // jsonKey is only a fallback used before the list loads. The first module is
    // assumed to be grocery for the pre-load label fallback.
    final List<Widget> tabs = [];
    for (int i = 0; i < modules.length; i++) {
      final ModuleModel m = modules[i];
      final String id = m.id.toString();
      tabs.add(
        _HomeModuleTab(
          iconUrl: m.imageUrl,
          name: m.name,
          fallbackLabel: i == 0 ? groceriesLabel : pharmacyLabel,
          isActive: activeId == id,
          onTap: () => _onModuleTap(id),
          expand: splitEvenly,
        ),
      );
    }

    if (splitEvenly) {
      return Padding(
        padding: const EdgeInsetsDirectional.only(start: 16, end: 16),
        child: Row(
          spacing: 12,
          children: tabs.map((Widget t) => Expanded(child: t)).toList(),
        ),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      // Content padding, not a parent inset: the viewport runs the full width
      // so tabs are only ever clipped by the screen edge, while the first and
      // last still rest 16pt clear of it.
      padding: const EdgeInsetsDirectional.only(start: 16, end: 16),
      child: Row(spacing: 12, children: tabs),
    );
  }

  // switch active module, then refetch home + cart scoped to the new module
  Future<void> _onModuleTap(String moduleId) async {
    final moduleProvider = context.read<ModuleProvider>();
    if (!moduleProvider.switchModule(moduleId)) return;
    await moduleProvider.refreshForActiveModule(context);
  }

  // ---------------------------------------------------------------------------
  // Location row + Pro badge
  // ---------------------------------------------------------------------------
  Widget _buildLocationRow(BuildContext context) {
    final String address = Constant.session.getData(SessionManager.keyAddress);
    final bool showPro =
        Constant.session.isUserLoggedIn() &&
        Constant.session.isSubscriptionPlansAvailable();

    return Row(
      children: [
        // Location pin selector
        GestureDetector(
          onTap: () => _openLocationPicker(context),
          // Figma 63:2267 "Notification Container": 40x40, a 24 glyph inset 8,
          // radius 8 — not the 12 the search controls use.
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: _headerWash,
              borderRadius: BorderRadius.circular(8),
              boxShadow: _headerChipShadow,
            ),
            child: defaultImg(
              image: AppAssets.locationPinIcon,
              height: 24,
              width: 24,
              // `Brand/Foreground/Inverse`, same as the text beside it. The
              // asset is filled white, which was right on the old dark header
              // and is near-invisible on the brand one.
              iconColor: context.colors.brandForegroundInverse,
            ),
          ),
        ),
        getSizedBox(width: 12),
        // Greeting / address texts
        Expanded(
          child: GestureDetector(
            onTap: () => _openLocationPicker(context),
            behavior: HitTestBehavior.opaque,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: CustomTextLabel(
                        jsonKey: deliveryToLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.titleMedium.copyWith(
                          color: context.colors.brandForegroundInverse,
                        ),
                      ),
                    ),
                    getSizedBox(width: 4),
                    // 18x18 frame, per Figma 63:2272. The glyph inside is a
                    // small chevron with padding around it — `icDropDownIcon`
                    // is a tall triangle cropped tight to its box, so at this
                    // size it rendered as a blob twice the intended weight.
                    defaultImg(
                      image: AppAssets.arrowDownIcon,
                      height: 20,
                      width: 20,
                      iconColor: context.colors.brandForegroundInverse,
                    ),
                  ],
                ),
                address.isNotEmpty
                    ? CustomTextLabel(
                        text: address,
                        maxLines: 1,
                        softWrap: true,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodySmall.copyWith(
                          color: context.colors.brandForegroundInverse
                              .withValues(alpha: 0.7),
                        ),
                      )
                    : CustomTextLabel(
                        jsonKey: addNewAddressLabel,
                        maxLines: 1,
                        softWrap: true,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodySmall.copyWith(
                          color: context.colors.brandForegroundInverse
                              .withValues(alpha: 0.7),
                        ),
                      ),
              ],
            ),
          ),
        ),
        // Fade + grow the badge in when subscription state loads, so it does
        // not snap in abruptly after the user-detail API resolves.
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: SizeTransition(
              axis: Axis.horizontal,
              sizeFactor: animation,
              child: child,
            ),
          ),
          child: showPro
              ? Padding(
                  key: const ValueKey('pro-badge'),
                  padding: const EdgeInsetsDirectional.only(start: 12),
                  child: _buildProBadge(context),
                )
              : const SizedBox.shrink(key: ValueKey('pro-badge-empty')),
        ),
      ],
    );
  }

  Widget _buildProBadge(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.pushNamed(context, subscriptionScreen),
      child: Container(
        padding: const EdgeInsetsDirectional.only(
          start: 4,
          end: 12,
          top: 4,
          bottom: 4,
        ),
        // Figma 63:2274: `Background/Inverse`, so it inverts with the mode —
        // near-black on the light header, paper on the dark one. Pinning it to
        // the primitive ramp's neutral900 made it near-black in both.
        decoration: BoxDecoration(
          color: context.colors.backgroundInverse,
          borderRadius: BorderRadius.circular(100),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              // Flat `Background/Default`. The white-to-83%-white gradient this
              // replaces is not in the design — Figma has a solid fill here,
              // and on a badge 24pt across the ramp was invisible anyway.
              decoration: BoxDecoration(
                color: context.colors.backgroundDefault,
                borderRadius: BorderRadius.circular(100),
              ),
              child: defaultImg(
                image: AppAssets.boltIcon,
                height: 16,
                width: 16,
                // The inverse of the chip it sits in, so it stays legible when
                // the pair flips: dark bolt on a white chip in light mode,
                // light bolt on a black one in dark. The asset's own #212121
                // fill only worked on the light side.
                iconColor: context.colors.backgroundInverse,
              ),
            ),
            getSizedBox(width: 8),
            Builder(
              builder: (context) {
                final String subscriptionName = Constant.session
                    .getSubscriptionName();
                return subscriptionName.isNotEmpty
                    ? CustomTextLabel(
                        text: subscriptionName,
                        style: AppTypography.titleSmall.copyWith(
                          color: context.colors.backgroundDefault,
                        ),
                      )
                    : CustomTextLabel(
                        jsonKey: proLabel,
                        style: AppTypography.titleSmall.copyWith(
                          color: context.colors.backgroundDefault,
                        ),
                      );
              },
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Search row
  // ---------------------------------------------------------------------------
  Widget _buildSearchRow(BuildContext context) {
    // Figma "Search Container" (63:2181), both modes: `Surface/Default` on the
    // brand header, no border. The token already differs by mode — near-white
    // in light, #0d0d0d in dark — so the field separates from the orange either
    // way without a hand-picked hex. The three literals that used to live here
    // (#2A333E, #B8BEC6) bypassed the token layer, so a client rebranding
    // through /api/theme got a header that moved and a field that did not.
    final Color fieldColor = context.colors.surfaceDefault;
    final Color fieldIconColor = context.colors.foregroundPrimary;
    final Color hintColor = context.colors.foregroundPlaceholder;
    return Row(
      children: [
        // Input field
        Expanded(
          child: GestureDetector(
            onTap: () => Navigator.pushNamed(context, productSearchScreen),
            child: Container(
              // 12 vertical, not 10: the field is 48 tall in Figma and the icons
              // inside it are 24, so the padding is what makes up the rest.
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: fieldColor,
                borderRadius: BorderRadius.circular(12),
                // Figma carries this in both modes; it used to be light-only,
                // back when dark mode had no brand header to lift off.
                boxShadow: _headerChipShadow,
              ),
              child: Row(
                children: [
                  defaultImg(
                    image: AppAssets.searchIcon,
                    height: 24,
                    width: 24,
                    iconColor: fieldIconColor,
                  ),
                  getSizedBox(width: 16),
                  Expanded(
                    child: CustomTextLabel(
                      jsonKey: productSearchHintLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      // Figma `eGrocer/label/large` — 14 Medium. titleSmall is
                      // the same size at w700, which read as a filled-in value
                      // rather than a placeholder.
                      style: AppTypography.labelLarge.copyWith(
                        color: hintColor,
                      ),
                    ),
                  ),
                  getSizedBox(width: 16),
                  // Live, and at full strength: tapping it goes to the search
                  // screen and opens the mic there. Voice cannot start here —
                  // the home bar is a launcher with no field to put the words
                  // into, so the screen that owns the field starts it.
                  //
                  // Its own detector, nested inside the field's: the mic claims
                  // its 24pt and the rest of the bar still navigates normally.
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => Navigator.pushNamed(
                      context,
                      productSearchScreen,
                      arguments: true,
                    ),
                    child: defaultImg(
                      image: AppAssets.voiceSearchIcon,
                      height: 24,
                      width: 24,
                      iconColor: fieldIconColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        getSizedBox(width: 16),
        // Scanner action button
        GestureDetector(
          onTap: () => _openScanner(context),
          child: Container(
            // 48x48 in Figma, same as the field beside it: 12 around a 24 icon.
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              // Match the search-field surface.
              color: fieldColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: defaultImg(
              image: AppAssets.barcodeScannerIcon,
              height: 24,
              width: 24,
              iconColor: fieldIconColor,
            ),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Actions
  // ---------------------------------------------------------------------------
  void _openLocationPicker(BuildContext context) {
    Navigator.pushNamed(
      context,
      confirmLocationScreen,
      arguments: [null, "location"],
    ).then((value) async {
      if (value is bool && value == true) {
        if (!context.mounted) return;
        Map<String, String> params = await Constant.getProductsDefaultParams();
        if (!context.mounted) return;
        await context.read<HomeScreenProvider>().getHomeScreenApiProvider(
          context: context,
          params: params,
        );
      }
    });
  }

  Future<void> _openScanner(BuildContext context) async {
    final status = await hasCameraPermissionGiven(context);
    if (!context.mounted) return;
    if (status.isGranted) {
      final value = await Navigator.pushNamed(context, barCodeScanner);
      if (value != "-1" && value != null) {
        Navigator.pushNamed(
          context,
          productListScreen,
          // [from, id, title]. The scanned code doubles as the title so the
          // page says which barcode produced the list.
          arguments: ["barcode", value.toString(), value.toString()],
        );
      }
    } else if (status.isDenied) {
      await Permission.camera.request();
    } else if (status.isPermanentlyDenied) {
      if (!Constant.session.getBoolData(
        SessionManager.keyPermissionCameraHidePromptPermanently,
      )) {
        showModalBottomSheet(
          context: context,
          builder: (context) => Wrap(
            children: [
              PermissionHandlerBottomSheet(
                titleJsonKey: cameraPermissionTitleLabel,
                messageJsonKey: cameraPermissionMessageLabel,
                sessionKeyForAskNeverShowAgain:
                    SessionManager.keyPermissionCameraHidePromptPermanently,
              ),
            ],
          ),
        );
      }
    }
  }
}

/// Single module mode tab (active / inactive states).
///
/// Icon + name come from the API ([iconUrl] / [name]); [fallbackIcon] (local
/// asset) and [fallbackLabel] (jsonKey) are only used before the modules list
/// has loaded. The icon is tinted to match the label so a single API SVG reads
/// correctly in both the active (dark) and inactive (light) states.
class _HomeModuleTab extends StatelessWidget {
  final String iconUrl;
  final String name;
  final String fallbackLabel;
  final bool isActive;
  final VoidCallback onTap;

  /// Fill the width handed down instead of hugging the label. Set when the tabs
  /// share the row evenly; the scrolling row leaves it false, where the tab has
  /// no width to fill.
  final bool expand;

  const _HomeModuleTab({
    required this.iconUrl,
    required this.name,
    required this.fallbackLabel,
    required this.isActive,
    required this.onTap,
    this.expand = false,
  });

  /// Gap left between a revealed tab and the screen edge. Matches the row's own
  /// content padding, so a tab scrolled into view sits where the first and last
  /// tabs already rest rather than flush against the edge.
  static const double _revealMargin = 16;

  /// Scrolls a partly-clipped tab fully into view, and does nothing otherwise.
  ///
  /// With three or more modules the row scrolls, so the tab at the screen edge
  /// is usually cut in half. Tapping it switched module but left it cut, and the
  /// user had to scroll by hand to see which one they had picked.
  ///
  /// Deliberately not `Scrollable.ensureVisible`: with an explicit alignment it
  /// scrolls every time, so tapping an already-visible tab jerks the row
  /// sideways for no reason. Comparing the two reveal offsets against the
  /// current one gives the minimum scroll that fully reveals the tab, and
  /// no-ops when it is already whole.
  ///
  /// Only called from the scrolling row. In the two-module layout the nearest
  /// scrollable is the *page*, and revealing there would scroll the home feed
  /// vertically on every module tap.
  void _revealSelf(BuildContext context) {
    final ScrollableState? scrollable = Scrollable.maybeOf(context);
    final RenderObject? object = context.findRenderObject();
    if (scrollable == null || object == null || !object.attached) return;

    final ScrollPosition position = scrollable.position;
    // Offsets at which this tab's leading / trailing edge would meet the
    // viewport's matching edge.
    final double leading = RenderAbstractViewport.of(
      object,
    ).getOffsetToReveal(object, 0).offset;
    final double trailing = RenderAbstractViewport.of(
      object,
    ).getOffsetToReveal(object, 1).offset;

    final double target;
    if (position.pixels > leading) {
      target = leading - _revealMargin; // clipped at the start edge
    } else if (position.pixels < trailing) {
      target = trailing + _revealMargin; // clipped at the end edge
    } else {
      return; // already whole
    }

    position.animateTo(
      target.clamp(position.minScrollExtent, position.maxScrollExtent),
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  /// [name] comes from the API; [fallbackLabel] is the local jsonKey shown
  /// until the modules list has loaded.
  Widget _label(Color color) => CustomTextLabel(
    text: name.trim().isNotEmpty ? name : null,
    jsonKey: name.trim().isNotEmpty ? null : fallbackLabel,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    // Figma `eGrocer/body/large` — 16 Medium. titleMedium is the same size at
    // w600, which made every tab read as selected.
    style: AppTypography.bodyLarge.copyWith(color: color),
  );

  @override
  Widget build(BuildContext context) {
    // What the tab sits on decides the inactive colours, and it is the brand
    // header in both modes now — so Figma's Brand/Foreground/Inverse either
    // way, with no branch. This used to fork on the theme because dark mode
    // dropped the header to a neutral surface, where that token would vanish.
    final Color onHeader = context.colors.brandForegroundInverse;

    // The active pill is `Brand/Foreground/Inverse`, so it flips with the mode:
    // white on the light header, near-black on the dark one. It used to be
    // pinned to the primitive ramp's neutral50 — always paper — which in dark
    // mode put a white pill on the orange header where the design has a dark
    // one.
    final Color pill = context.colors.brandForegroundInverse;

    // `Foreground/Secondary`, which flips with the pill it sits on. The old
    // neutral900 was fine on a white pill and invisible on a near-black one.
    final Color labelColor = isActive
        ? context.colors.foregroundSecondary
        : onHeader;
    // Icon parts company with the label on the active tab: the tint is applied
    // as srcIn so it flattens the API SVG to one colour, and the design keeps
    // that glyph brand-coloured on the white pill.
    final Color iconTint = isActive
        ? context.colors.brandBackgroundDefault
        : onHeader;

    return GestureDetector(
      onTap: () {
        // `expand` is only set in the two-module layout, which does not scroll.
        if (!expand) _revealSelf(context);
        onTap();
      },
      behavior: HitTestBehavior.opaque,
      child: Container(
        // Figma 721:7881: 44 tall, 8 before the icon and 16 after the label —
        // asymmetric because the icon slot carries its own breathing room and
        // the label does not.
        padding: const EdgeInsetsDirectional.only(
          start: 8,
          end: 16,
          top: 6,
          bottom: 6,
        ),
        decoration: BoxDecoration(
          // Inactive: the header colour with a 16% white wash over it, which is
          // what Figma's "Style Teal" resolves to here — see [_headerWash].
          // Tinting with `onHeader` instead meant a 20% *black* wash in dark
          // mode, darkening the pill where the design lightens it.
          color: isActive ? pill : _headerWash,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // 32 slot around a 24 glyph (Figma 2109:3041). It used to be 15
            // wide holding a 24 glyph, so the icon overflowed 4.5 either side
            // and ate into the 8 gap before the label.
            SizedBox(
              width: 32,
              height: 32,
              child: Center(
                child: setNetworkSvgImg(
                  url: iconUrl,
                  height: 24,
                  width: 24,
                  iconColor: iconTint,
                ),
              ),
            ),
            getSizedBox(width: 8),
            // Sharing the row evenly gives the tab a bounded width, so the
            // label flexes down to whatever is left. Scrolling leaves the row
            // unbounded, where a flex child throws — hence the fixed cap there,
            // which only exists to stop one absurd module name producing a pill
            // wider than the screen.
            if (expand)
              Flexible(child: _label(labelColor))
            else
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 160),
                child: _label(labelColor),
              ),
          ],
        ),
      ),
    );
  }
}
