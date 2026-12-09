class AppAssets {
  // Theme-aware illustrations. Same filename in assets/svg/illustrations/light
  // and /dark; resolve with Constant.themedSvg(...). Names below map to the
  // screen each is used on (files keep their Figma-exported Onboarding_N name).
  static const String introSlide1 = 'Onboarding_1'; // onboarding slide 1
  static const String introSlide2 = 'Onboarding_2'; // onboarding slide 2
  static const String introSlide3 = 'Onboarding_3'; // onboarding slide 3
  static const String loginHero = 'Onboarding_4'; // welcome-back screen
  static const String verificationHero = 'Onboarding_5'; // otp screen

  // Bottom navigation (Figma 93:2435). Tinted in code with a ColorFilter, so
  // one file per state covers both themes — unlike the older nav icons these
  // replace, which needed a _dark twin because getDarkLightIcon let the file's
  // own colour show through.
  // Active tabs take the filled (vuesax "bold") glyph, per Figma 1641:5323.
  // The outline and filled files are the same 24pt box, so swapping one for the
  // other cannot shift the row.
  static const String navHomeIcon = 'nav/nav_home_icon';
  static const String navHomeActiveIcon = 'nav/nav_home_active_icon';
  static const String navCategoryIcon = 'nav/nav_category_icon';
  static const String navCategoryActiveIcon = 'nav/nav_category_active_icon';
  static const String navCartIcon = 'nav/nav_cart_icon';
  static const String navCartActiveIcon = 'nav/nav_cart_active_icon';
  static const String navProfileIcon = 'nav/nav_profile_icon';
  static const String navProfileActiveIcon = 'nav/nav_profile_active_icon';

  /// Outline heart, shared with the product-detail favourite toggle.
  static const String wishlistIcon = 'icons/wishlist_icon';

  /// Rx glyph for the pharmacy prescription badge (Figma 181:3004). Separate
  /// from [prescriptionIcon], which the cart row uses at 16pt.
  static const String prescriptionRxIcon = 'icons/prescription_rx_icon';

  static const String hidePasswordIcon = 'icons/hide_password';
  static const String showPasswordIcon = 'icons/show_password';
  static const String cartDeleteIcon = 'icons/cart_delete';
  /// The two mode marks on checkout's Choose Payment card (Figma 1572:6730):
  /// a card terminal for Pay Now, banknotes for Pay On Delivery. Both are
  /// single-colour outlines exported at 24pt and tinted in code, so one file
  /// serves both themes.
  ///
  /// [moneysIcon] also stands for cash on delivery wherever the payment methods
  /// are listed, replacing the deleted `ic_cod` — a full-colour illustration
  /// that read as a sticker beside nine flat brand marks.
  static const String cardPosIcon = 'payment/card_pos';
  static const String moneysIcon = 'icons/moneys';

  /// Navigation arrow on checkout's self-pickup strip — the "Direct Me" action
  /// that opens maps (Figma 338:9502). Exported at 18pt, tinted in code.
  static const String directionIcon = 'icons/direction_icon';

  /// Pencil-over-rule from the design system (Figma 338:9478), used by the Edit
  /// action on checkout's address strip. Distinct from [editIcon], a plain
  /// pencil with no rule under it, which the profile and the old checkout still
  /// use — those screens are not redesigned yet, and swapping their glyph here
  /// would change them ahead of their own designs.
  static const String edit2Icon = 'icons/edit_2_icon';

  /// The same pencil at 24pt in the outline weight, used inside the
  /// instructions input (Figma `1713:6037`). Separate file because the 18pt
  /// linear cut is drawn for its size and thins out when scaled up.
  static const String edit2OutlineIcon = 'icons/edit_2_outline_icon';

  static const String icPaytabsIcon = 'payment/ic_paytabs';
  static const String icMidtransIcon = 'payment/ic_midtrans';
  static const String icPhonepeIcon = 'payment/ic_phonepe';
  static const String icRazorpayIcon = 'payment/ic_razorpay';
  static const String icCashfreeIcon = 'payment/ic_cashfree';
  static const String icPaystackIcon = 'payment/ic_paystack';
  static const String icStripeIcon = 'payment/ic_stripe';
  static const String icPaypalIcon = 'payment/ic_paypal';
  static const String productCartIcon = 'icons/product_cart_icon';
  static const String cartRemoveIcon = 'icons/cart_remove';
  static const String cartAddIcon = 'icons/cart_add';
  static const String productVegIndicatorIcon = 'icons/product_veg_indicator';
  static const String productNonVegIndicatorIcon = 'icons/product_non_veg_indicator';
  static const String rateIcon = 'icons/rate_icon';
  static const String icDropDownIcon = 'icons/ic_drop_down';

  /// The scroll-to-top chip's glyph (Figma `vuesax/outline/arrow-up`,
  /// 721:8763). A hairline shaft with a chevron head — Material's
  /// `arrow_upward` stood in for it and carries a solid triangular head at a
  /// heavier weight.
  static const String arrowUpIcon = 'icons/arrow_up';

  /// The trailing chevron on the "View More" pill (Figma
  /// `vuesax/linear/arrow-right`).
  ///
  /// Distinct from [arrowRightIcon], which is a solid glyph at a heavier
  /// weight: this one is drawn as a 1.125pt stroke, so it reads as a quiet
  /// affordance rather than a primary action.
  static const String chevronRightIcon = 'icons/arrow_right';

  /// The header's "change address" chevron (Figma `vuesax/bold/arrow-down`).
  ///
  /// Separate from [icDropDownIcon], which the variant pickers use, because the
  /// two are drawn to different scales: this one is a small chevron inside an
  /// 18x18 frame with padding, while `ic_drop_down` is a tall triangle cropped
  /// tight to its box. Swapping one for the other silently resizes whichever
  /// call site it lands in.
  static const String arrowDownIcon = 'icons/arrow_down';
  static const String placeholderIcon = 'logo/placeholder';
  static const String icArrowBackIcon = 'icons/ic_arrow_back';
  static const String voiceSearchIcon = 'icons/voice_search_icon';
  static const String barcodeScannerIcon = 'icons/barcode_scanner_icon';
  static const String notificationIcon = 'icons/notification_icon';
  static const String icDoneIcon = 'icons/ic_done';
  static const String timerIcon = 'icons/timer';
  static const String icErrorIcon = 'icons/ic_error';
  static const String icWarningIcon = 'icons/ic_warning';
  static const String appUpdateIcon = 'illustrations/app_update';
  static const String editIcon = 'icons/edit_icon';
  static const String orderPlacedIcon = 'illustrations/order_placed';
  static const String filterIcon = 'icons/filter_icon';
  static const String sortingIcon = 'icons/sorting_icon';
  // Figma redesign icons (product-list bottom bar).
  static const String filterSettingIcon = 'icons/filter_setting_icon';
  static const String sortIcon = 'icons/sort_icon';
  /// No arrow_left_icon.svg was ever cut, so this pointed at a file that does
  /// not exist and every back button drawn with it threw at load. Aliases the
  /// back arrow the app already ships, the mirror of [arrowRightIcon]'s.
  static const String arrowLeftIcon = 'icons/ic_arrow_back';
  static const String gridViewIcon = 'icons/grid_view_icon';
  static const String listViewIcon = 'icons/list_view_icon';
  /// The brand mark, one file per theme. Both are plain exports: the halves
  /// that are not brand-coloured are near-black in [logoLightIcon] and white in
  /// [logoDarkIcon], so each one only reads on the surface it was cut for.
  /// Resolve with `Constant.themedLogo` rather than naming a variant here,
  /// unless the surface behind it is fixed regardless of theme.
  ///
  /// Kept as two whole files rather than one recoloured at runtime because
  /// these are reskin assets. A client drops their own pair in and is done —
  /// no editing fills inside the SVG, no matching hex codes in Dart.
  static const String logoLightIcon = 'logo/logo_light';
  static const String logoDarkIcon = 'logo/logo_dark';
  static const String underMaintenanceIcon = 'illustrations/under_maintenance';
  static const String couponIcon = 'illustrations/coupon';
  static const String walletIcon = 'icons/wallet';
  static const String myLocationIcon = 'icons/my_location_icon';
  static const String addressIcon = 'icons/address_icon';
  static const String referAndEarnIcon = 'illustrations/refer_and_earn';
  static const String rfArrowRightIcon = 'icons/rf_arrow_right';
  static const String defaultUserIcon = 'illustrations/default_user';
  static const String ordersIcon = 'icons/orders';
  static const String homeMapIcon = 'illustrations/home_map_icon';
  static const String uploadIcon = 'icons/upload';

  /// Thumbnail stand-in for a PDF attachment on a rating submission. Pointed at
  /// `pdf`, which was never cut — so the one branch that draws it threw at load.
  /// Aliases the document glyph the app already ships until a PDF mark exists.
  static const String pdfIcon = 'icons/document_upload_icon';
  static const String shareIcon = 'icons/share_icon';
  static const String productCancellableIcon = 'icons/product_cancellable';
  static const String productNonCancellableIcon = 'icons/product_non_cancellable';
  static const String productReturnableIcon = 'icons/product_returnable';
  static const String productNonReturnableIcon = 'icons/product_non_returnable';
  static const String walletHistoryIcon = 'icons/wallet_history_icon';
  static const String transactionIcon = 'icons/transaction_icon';
  static const String passwordIcon = 'icons/password_icon';
  static const String themeIcon = 'icons/theme_icon';
  static const String translateIcon = 'icons/translate_icon';
  static const String settingsIcon = 'icons/settings';
  static const String referFriendIcon = 'icons/refer_friend_icon';
  static const String contactIcon = 'icons/contact_icon';
  static const String aboutIcon = 'icons/about_icon';
  static const String rateUsIcon = 'icons/rate_us_icon';
  static const String faqIcon = 'icons/faq_icon';
  static const String termsIcon = 'icons/terms_icon';
  static const String privacyIcon = 'icons/privacy_icon';
  static const String logoutIcon = 'icons/logout_icon';
  static const String deleteUserAccountIcon = 'icons/delete_user_account_icon';
  static const String referStep1Icon = 'illustrations/refer_step_1';
  static const String referStep2Icon = 'illustrations/refer_step_2';
  static const String referStep3Icon = 'illustrations/refer_step_3';
  static const String referStep4Icon = 'illustrations/refer_step_4';
  static const String appleLogoIcon = 'payment/apple_logo';
  static const String googleLogoIcon = 'payment/google_logo';
  static const String emailLogoIcon = 'payment/email_logo';
  static const String lockIcon = 'icons/lock';
  static const String emailOutlineIcon = 'icons/email_outline_icon';
  static const String phoneLogoIcon = 'payment/phone_logo';
  static const String blogIcon = 'icons/blog_icon';
  static const String productRequestIcon = 'icons/product_request_icon';
  static const String subscriptionIcon = 'icons/subscription_icon';
  static const String subscriptionMaxIcon = 'icons/subscription_max_icon';
  static const String subscriptionFreeDeliveryIcon = 'icons/subscription_free_delivery_icon';
  static const String subscriptionActiveIcon = 'icons/subscription_active_icon';
  static const String subscriptionFaqsIcon = 'icons/subscription_faqs_icon';
  static const String subscriptionPlanIcon = 'icons/subscription_plan_icon';
  static const String subscriptionSaveAmountIcon = 'icons/subscription_save_amount_icon';
  static const String subscriptionSuccessIcon = 'illustrations/subscription_success_icon';
  static const String icDpoIcon = 'payment/ic_dpo';

  // Home redesign - Top Section icons
  static const String boltIcon = 'icons/bolt_icon';
  static const String locationPinIcon = 'icons/location_pin';
  static const String searchIcon = 'icons/search_icon';
  static const String addIcon = 'icons/add_icon';

  // Checkout redesign (Figma 429:6532). All tinted in code, one file per glyph.

  /// vuesax `home-2`, for the Delivery fulfilment tab. The nav bar's home glyph
  /// is the same family, so it matches without a new cut.
  static const String deliveryHomeIcon = 'nav/nav_home_icon';

  /// vuesax `shop`, for the Pick Up fulfilment tab. Stroked rather than filled,
  /// which the srcIn tint handles the same way.
  static const String pickUpShopIcon = 'icons/shop_icon';

  // Cart redesign (Figma 429:6531). Tinted in code, so one file covers both
  // themes. The counter borrows cartAdd/cartRemove above until 24pt add and
  // minus glyphs exist — the qty_* pair was 18pt art scaled up.
  //
  // The Figma exports these were cut from are gone: they carried
  // `fill="var(--fill-0, …)"`, which flutter_svg cannot parse, and the art
  // underneath was wrong too (the trash lid and handle came out as zero-area
  // slivers). Each name below borrows the nearest glyph the app already ships
  // so the screens render while the designer re-cuts them. Point them back at
  // their own files when the clean exports land — no call site changes.

  /// vuesax `add` — the same glyph the deleted 18pt export was cut from.
  static const String addSmallIcon = 'icons/add_icon';

  /// Gift box with a bow, borrowed from the promo screen's empty state: the
  /// only gift art the app ships. Single fill, so it tints cleanly.
  static const String giftIcon = 'icons/gift_icon';

  /// vuesax outline arrow-right, the design system's arrow. The `ic_` prefix is
  /// historical — the file itself is the vuesax glyph, not a Material one.
  static const String arrowRightIcon = 'icons/ic_arrow_forward';

  /// Stands in for promo artwork the admin never uploaded. vuesax
  /// discount-shape: a scalloped badge with a percent slash.
  static const String discountShapeIcon = 'icons/discount_shape_icon';

  /// The profile screen's bin — same vuesax outline family, single fill, so the
  /// srcIn tint stays uniform. Filename reflects where that art was first used,
  /// not what it draws.
  static const String trashIcon = 'icons/delete_user_account_icon';

  /// Dark disc with a cross knocked out of it: the same two-tone build as the
  /// export it replaces, so it stays untinted at the call site.
  static const String closeCircleIcon = 'icons/dialog_close';

  /// Cloud-upload where the design asks for document-upload. Closest the app
  /// ships; the metaphor is a little off.
  static const String documentUploadIcon = 'icons/document_upload_icon';

  static const String prescriptionIcon = 'icons/prescription_icon';

  /// No bare cross ships anywhere, so the sheet's close button rotates this 45°
  /// — which is how the original export was built too: its root group was
  /// literally `<g id="add">`.
  static const String closeIcon = addSmallIcon;

  /// Wanted vuesax search-normal; this is search-status, the variant carrying
  /// the extra status lines beside the lens.
  static const String searchNormalIcon = 'icons/search_icon';

  // ── Empty states ────────────────────────────────────────────────────────
  //
  // Drawn when a list comes back with nothing in it. These were the last
  // assets still named by a bare string at the call site, which is how they
  // dodged every rename: a const that stops resolving is caught by
  // `test/asset_manifest_test.dart`, a loose "no_order_icon" is not.
  static const String noAddressIcon = 'illustrations/no_address_icon';
  static const String noFaqIcon = 'illustrations/no_faq_icon';
  static const String noInternetIcon = 'illustrations/no_internet_icon';
  static const String noNotificationIcon = 'illustrations/no_notification_icon';
  static const String noOrderIcon = 'illustrations/no_order_icon';
  static const String noProductIcon = 'illustrations/no_product_icon';
  static const String noPromoCodeIcon = 'illustrations/no_promo_code';
  static const String noSearchFoundIcon = 'illustrations/no_search_found_icon';
  static const String noTransactionIcon = 'illustrations/no_transaction';
  static const String noWishlistIcon = 'illustrations/no_wishlist_icon';
  static const String cartEmptyIcon = 'illustrations/cart_empty';
  static const String somethingWentWrongIcon =
      'illustrations/something_went_wrong';

  /// Live order tracking — the courier and the destination pin on the map card.
  static const String deliveryBoyIcon = 'illustrations/delivery_boy';
  static const String customerLocationIcon = 'illustrations/customer_location';

  // ── Order status timeline ───────────────────────────────────────────────
  //
  // One per step of the order lifecycle, picked by status code in
  // `orderTrackerItemContainer.dart`. Order matters there, not here.
  static const String statusAwaitingPaymentIcon =
      'status/status_icon_awaiting_payment';
  static const String statusReceivedIcon = 'status/status_icon_received';
  static const String statusProcessIcon = 'status/status_icon_process';
  static const String statusShippedIcon = 'status/status_icon_shipped';
  static const String statusOutForDeliveryIcon =
      'status/status_icon_out_for_delivery';
  static const String statusDeliveredIcon = 'status/status_icon_delivered';
  static const String statusCancelIcon = 'status/status_icon_cancel';
  static const String statusReturnedIcon = 'status/status_icon_returned';
}
