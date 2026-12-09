// GENERATED — do not edit by hand.
// Source: design/tokens/kigen/design-tokens-2026-07-20.json (Figma export 2026-07-20).
// Regenerate: python3 tool/gen_kigen.py. Values are verbatim from Figma.

import 'package:flutter/material.dart';

import 'kigen_semantic.dart';

/// Layer 3 — component tokens. Each aliases a semantic role (or a literal, for the
/// few transparent/fixed values Figma hard-codes). Mode is already resolved in the
/// semantic instance passed to [from], so one factory serves both modes.
@immutable
class KigenComponentColors {
  /// Transparent background for the normal outline button
  final Color buttonOutlineBackgroundDefault;

  /// Transparent background when disabled
  final Color buttonOutlineBackgroundDisabled;

  /// Dark button background on hover
  final Color buttonOutlineBackgroundHover;

  /// Dark button background while pressed
  final Color buttonOutlineBackgroundPressed;

  /// Normal dark button text and icon
  final Color buttonOutlineForegroundDefault;

  /// Muted text and icon when disabled
  final Color buttonOutlineForegroundDisabled;

  /// Normal dark button text and icon
  final Color buttonOutlineForegroundHover;

  /// Normal dark outline button border
  final Color buttonOutlineBorderDefault;

  /// Dark border on hover
  final Color buttonOutlineBorderHover;

  /// Dark border while the button is pressed
  final Color buttonOutlineBorderPressed;

  /// Muted border when disabled
  final Color buttonOutlineBorderDisabled;

  /// Orange focus ring during keyboard navigation
  final Color buttonOutlineFocusFocus;

  /// Default background for the main action button
  final Color buttonPrimaryBackgroundDefault;

  /// Background shown when hovering over the primary button
  final Color buttonPrimaryBackgroundHover;

  /// Background shown while pressing the primary button
  final Color buttonPrimaryBackgroundPressed;

  /// Background shown while pressing the primary button
  final Color buttonPrimaryBackgroundDisabled;

  /// Text and icon inside the primary button
  final Color buttonPrimaryForegroundDefault;

  /// Text and icon when the primary button is disabled
  final Color buttonPrimaryForegroundDisabled;

  /// Text and icon inside the primary button
  final Color buttonPrimaryForegroundHover;

  /// Default border around the primary button
  final Color buttonPrimaryBorderDefault;

  /// Border shown while hovering over the primary button
  final Color buttonPrimaryBorderHover;

  /// Border shown while pressing the primary button
  final Color buttonPrimaryBorderPressed;

  /// Border shown when the primary button is disabled
  final Color buttonPrimaryBorderDisabled;

  /// Focus ring shown during keyboard navigation
  final Color buttonPrimaryFocusFocus;

  /// Default background for the dark secondary button
  final Color buttonSecondaryBackgroundDefault;

  /// Background shown when hovering over the secondary button
  final Color buttonSecondaryBackgroundHover;

  /// Background shown while pressing the secondary button
  final Color buttonSecondaryBackgroundPressed;

  /// Background shown when the secondary button is disabled
  final Color buttonSecondaryBackgroundDisabled;

  /// Text and icon inside the secondary button
  final Color buttonSecondaryForegroundDefault;

  /// Text and icon when the secondary button is disabled
  final Color buttonSecondaryForegroundDisabled;

  /// Default border around the secondary button
  final Color buttonSecondaryBorderDefault;

  /// Border shown while hovering over the secondary button
  final Color buttonSecondaryBorderHover;

  /// Border shown while pressing the secondary button
  final Color buttonSecondaryBorderPressed;

  /// Border shown when the secondary button is disabled
  final Color buttonSecondaryBorderDisabled;

  /// Focus ring shown during keyboard navigation
  final Color buttonSecondaryFocusFocus;

  /// Default link button text and icon
  final Color buttonLinkForegroundDefault;

  /// Link button text and icon shown on hover
  final Color buttonLinkForegroundHover;

  /// Link button text and icon shown while pressed
  final Color buttonLinkForegroundPressed;

  /// Text and icon when the link button is disabled
  final Color buttonLinkForegroundDisabled;

  /// Focus indicator shown during keyboard navigation
  final Color buttonLinkFocusFocus;

  /// Default red background for a destructive action
  final Color buttonDestructiveBackgroundDefault;

  /// Red background shown when hovering over the destructive button
  final Color buttonDestructiveBackgroundHover;

  /// Red background shown while pressing the destructive button
  final Color buttonDestructiveBackgroundPressed;

  /// Background shown when the destructive button is disabled
  final Color buttonDestructiveBackgroundDisabled;

  /// Text and icon inside the destructive button
  final Color buttonDestructiveForegroundDefault;

  /// Text and icon when the destructive button is disabled
  final Color buttonDestructiveForegroundDisabled;

  /// Default border around the destructive button
  final Color buttonDestructiveBorderDefault;

  /// Border shown when hovering over the destructive button
  final Color buttonDestructiveBorderHover;

  /// Border shown while pressing the destructive button
  final Color buttonDestructiveBorderPressed;

  /// Border shown when the destructive button is disabled
  final Color buttonDestructiveBorderDisabled;

  /// Focus ring shown during keyboard navigation
  final Color buttonDestructiveFocusFocus;

  /// Muted background for the unavailable button
  final Color buttonDisabledBackgroundDefault;

  /// Text and icon inside the destructive button
  final Color buttonDisabledForegroundDefault;
  final Color formColor;

  /// Normal input background
  final Color formDefaultBackground;

  /// Normal input border
  final Color formDefaultBorder;

  /// Text entered inside the input
  final Color formDefaultText;

  /// Placeholder shown inside an empty input
  final Color formDefaultPlaceholder;

  /// Label shown above the input
  final Color formDefaultLabel;

  /// Required asterisk beside the label
  final Color formDefaultRequired;

  /// Normal helper text below the input
  final Color formDefaultHelper;

  /// Leading and trailing input icons
  final Color formDefaultIcon;

  /// Input background while active or filled
  final Color formFocusFilledBackground;

  /// Orange active input border
  final Color formFocusFilledBorder;

  /// Entered input value
  final Color formFocusFilledText;

  /// Placeholder while the active field is empty
  final Color formFocusFilledPlaceholder;

  /// Label above the active input
  final Color formFocusFilledLabel;

  /// Required-field asterisk
  final Color formFocusFilledRequired;

  /// Helper text below the active input
  final Color formFocusFilledHelper;

  /// Leading and trailing input icons
  final Color formFocusFilledIcon;

  /// Soft orange outer keyboard-focus ring
  final Color formFocusFilledFocusRing;

  /// Background of a successfully validated input
  final Color formSuccessBackground;

  /// Green validation border
  final Color formSuccessBorder;

  /// Valid entered value
  final Color formSuccessText;

  /// Placeholder when the field has no value
  final Color formSuccessPlaceholder;

  /// Label above the successful input
  final Color formSuccessLabel;

  /// Required-field asterisk
  final Color formSuccessRequired;

  /// Success or validation message
  final Color formSuccessHelper;

  /// Green success icon
  final Color formSuccessIcon;

  /// Background of an invalid input
  final Color formErrorBackground;

  /// Red validation border
  final Color formErrorBorder;

  /// Entered invalid value
  final Color formErrorText;

  /// Placeholder when the field has no value
  final Color formErrorPlaceholder;

  /// Label above the successful input
  final Color formErrorLabel;

  /// Required-field asterisk
  final Color formErrorRequired;

  /// Error or validation message
  final Color formErrorHelper;

  /// Red error icon
  final Color formErrorIcon;

  /// Muted disabled-input background
  final Color formDisabledBackground;

  /// Muted disabled-input border
  final Color formDisabledBorder;

  /// Existing value in a disabled input
  final Color formDisabledText;

  /// Disabled placeholder text
  final Color formDisabledPlaceholder;

  /// Disabled field label
  final Color formDisabledLabel;

  /// Muted required-field asterisk
  final Color formDisabledRequired;

  /// Disabled helper text
  final Color formDisabledHelper;

  /// Disabled leading and trailing icons
  final Color formDisabledIcon;

  /// Light green success-toast background
  final Color toastSuccessBackground;

  /// Green border around the success toast
  final Color toastSuccessBorder;

  /// Main success-toast title
  final Color toastSuccessTitle;

  /// Supporting success message
  final Color toastSuccessDescription;

  /// Green success icon or icon container
  final Color toastSuccessStatusIcon;

  /// Check icon inside the green status icon
  final Color toastSuccessStatusIconForeground;

  /// Close icon used to dismiss the toast
  final Color toastSuccessCloseIcon;

  /// Light red error-toast background
  final Color toastErrorBackground;

  /// Red border around the error toast
  final Color toastErrorBorder;

  /// Main error-toast title
  final Color toastErrorTitle;

  /// Supporting error message
  final Color toastErrorDescription;

  /// Red error icon or icon container
  final Color toastErrorStatusIcon;

  /// Error symbol inside the red status icon
  final Color toastErrorStatusIconForeground;

  /// Close icon used to dismiss the toast
  final Color toastErrorCloseIcon;

  /// Light orange warning-toast background
  final Color toastWarningBackground;

  /// Orange warning border
  final Color toastWarningBorder;

  /// Main warning-toast title
  final Color toastWarningTitle;

  /// Supporting warning message
  final Color toastWarningDescription;

  /// Orange warning icon or icon container
  final Color toastWarningStatusIcon;

  /// Warning symbol inside the status icon
  final Color toastWarningStatusIconForeground;

  /// Close icon used to dismiss the toast
  final Color toastWarningCloseIcon;

  /// Light blue information-toast background
  final Color toastInformationBackground;

  /// Blue border around the information toast
  final Color toastInformationBorder;

  /// Main information-toast title
  final Color toastInformationTitle;

  /// Supporting information message
  final Color toastInformationDescription;

  /// Blue information icon or icon container
  final Color toastInformationStatusIcon;

  /// Information symbol inside the status icon
  final Color toastInformationStatusIconForeground;

  /// Close icon used to dismiss the toast
  final Color toastInformationCloseIcon;

  /// Empty checkbox background
  final Color checkboxUncheckedBackground;

  /// Border around an unchecked checkbox
  final Color checkboxUncheckedBorder;

  /// Orange background when selected
  final Color checkboxCheckedBackground;

  /// Border around an checked checkbox
  final Color checkboxCheckedBorder;

  /// Check icon inside the selected checkbox
  final Color checkboxCheckedIcon;

  /// Empty radio-button background
  final Color radioUnselectedBackground;

  /// Empty radio-button background
  final Color radioUnselectedBorder;

  /// Background inside the selected radio
  final Color radioSelectedBackground;

  /// selected radio border
  final Color radioSelectedBorder;

  /// Orange dot inside the selected radio
  final Color radioSelectedIcon;

  /// Toggle track when switched off
  final Color toggleOffTrack;

  /// Circular toggle thumb in the off state
  final Color toggleOffThumb;

  /// Orange toggle track when switched on
  final Color toggleOnTrack;

  /// Light circular thumb inside the orange track
  final Color toggleOnThumb;

  const KigenComponentColors({
    required this.buttonOutlineBackgroundDefault,
    required this.buttonOutlineBackgroundDisabled,
    required this.buttonOutlineBackgroundHover,
    required this.buttonOutlineBackgroundPressed,
    required this.buttonOutlineForegroundDefault,
    required this.buttonOutlineForegroundDisabled,
    required this.buttonOutlineForegroundHover,
    required this.buttonOutlineBorderDefault,
    required this.buttonOutlineBorderHover,
    required this.buttonOutlineBorderPressed,
    required this.buttonOutlineBorderDisabled,
    required this.buttonOutlineFocusFocus,
    required this.buttonPrimaryBackgroundDefault,
    required this.buttonPrimaryBackgroundHover,
    required this.buttonPrimaryBackgroundPressed,
    required this.buttonPrimaryBackgroundDisabled,
    required this.buttonPrimaryForegroundDefault,
    required this.buttonPrimaryForegroundDisabled,
    required this.buttonPrimaryForegroundHover,
    required this.buttonPrimaryBorderDefault,
    required this.buttonPrimaryBorderHover,
    required this.buttonPrimaryBorderPressed,
    required this.buttonPrimaryBorderDisabled,
    required this.buttonPrimaryFocusFocus,
    required this.buttonSecondaryBackgroundDefault,
    required this.buttonSecondaryBackgroundHover,
    required this.buttonSecondaryBackgroundPressed,
    required this.buttonSecondaryBackgroundDisabled,
    required this.buttonSecondaryForegroundDefault,
    required this.buttonSecondaryForegroundDisabled,
    required this.buttonSecondaryBorderDefault,
    required this.buttonSecondaryBorderHover,
    required this.buttonSecondaryBorderPressed,
    required this.buttonSecondaryBorderDisabled,
    required this.buttonSecondaryFocusFocus,
    required this.buttonLinkForegroundDefault,
    required this.buttonLinkForegroundHover,
    required this.buttonLinkForegroundPressed,
    required this.buttonLinkForegroundDisabled,
    required this.buttonLinkFocusFocus,
    required this.buttonDestructiveBackgroundDefault,
    required this.buttonDestructiveBackgroundHover,
    required this.buttonDestructiveBackgroundPressed,
    required this.buttonDestructiveBackgroundDisabled,
    required this.buttonDestructiveForegroundDefault,
    required this.buttonDestructiveForegroundDisabled,
    required this.buttonDestructiveBorderDefault,
    required this.buttonDestructiveBorderHover,
    required this.buttonDestructiveBorderPressed,
    required this.buttonDestructiveBorderDisabled,
    required this.buttonDestructiveFocusFocus,
    required this.buttonDisabledBackgroundDefault,
    required this.buttonDisabledForegroundDefault,
    required this.formColor,
    required this.formDefaultBackground,
    required this.formDefaultBorder,
    required this.formDefaultText,
    required this.formDefaultPlaceholder,
    required this.formDefaultLabel,
    required this.formDefaultRequired,
    required this.formDefaultHelper,
    required this.formDefaultIcon,
    required this.formFocusFilledBackground,
    required this.formFocusFilledBorder,
    required this.formFocusFilledText,
    required this.formFocusFilledPlaceholder,
    required this.formFocusFilledLabel,
    required this.formFocusFilledRequired,
    required this.formFocusFilledHelper,
    required this.formFocusFilledIcon,
    required this.formFocusFilledFocusRing,
    required this.formSuccessBackground,
    required this.formSuccessBorder,
    required this.formSuccessText,
    required this.formSuccessPlaceholder,
    required this.formSuccessLabel,
    required this.formSuccessRequired,
    required this.formSuccessHelper,
    required this.formSuccessIcon,
    required this.formErrorBackground,
    required this.formErrorBorder,
    required this.formErrorText,
    required this.formErrorPlaceholder,
    required this.formErrorLabel,
    required this.formErrorRequired,
    required this.formErrorHelper,
    required this.formErrorIcon,
    required this.formDisabledBackground,
    required this.formDisabledBorder,
    required this.formDisabledText,
    required this.formDisabledPlaceholder,
    required this.formDisabledLabel,
    required this.formDisabledRequired,
    required this.formDisabledHelper,
    required this.formDisabledIcon,
    required this.toastSuccessBackground,
    required this.toastSuccessBorder,
    required this.toastSuccessTitle,
    required this.toastSuccessDescription,
    required this.toastSuccessStatusIcon,
    required this.toastSuccessStatusIconForeground,
    required this.toastSuccessCloseIcon,
    required this.toastErrorBackground,
    required this.toastErrorBorder,
    required this.toastErrorTitle,
    required this.toastErrorDescription,
    required this.toastErrorStatusIcon,
    required this.toastErrorStatusIconForeground,
    required this.toastErrorCloseIcon,
    required this.toastWarningBackground,
    required this.toastWarningBorder,
    required this.toastWarningTitle,
    required this.toastWarningDescription,
    required this.toastWarningStatusIcon,
    required this.toastWarningStatusIconForeground,
    required this.toastWarningCloseIcon,
    required this.toastInformationBackground,
    required this.toastInformationBorder,
    required this.toastInformationTitle,
    required this.toastInformationDescription,
    required this.toastInformationStatusIcon,
    required this.toastInformationStatusIconForeground,
    required this.toastInformationCloseIcon,
    required this.checkboxUncheckedBackground,
    required this.checkboxUncheckedBorder,
    required this.checkboxCheckedBackground,
    required this.checkboxCheckedBorder,
    required this.checkboxCheckedIcon,
    required this.radioUnselectedBackground,
    required this.radioUnselectedBorder,
    required this.radioSelectedBackground,
    required this.radioSelectedBorder,
    required this.radioSelectedIcon,
    required this.toggleOffTrack,
    required this.toggleOffThumb,
    required this.toggleOnTrack,
    required this.toggleOnThumb,
  });

  factory KigenComponentColors.from(KigenSemanticColors s) =>
      KigenComponentColors(
        buttonOutlineBackgroundDefault: const Color(0x00FFFFFF),
        buttonOutlineBackgroundDisabled: const Color(0x00FFFFFF),
        buttonOutlineBackgroundHover: s.backgroundInverse,
        buttonOutlineBackgroundPressed: s.foregroundPrimary,
        buttonOutlineForegroundDefault: s.foregroundPrimary,
        buttonOutlineForegroundDisabled: s.foregroundDisabled,
        buttonOutlineForegroundHover: s.brandForegroundInverse,
        buttonOutlineBorderDefault: s.foregroundPrimary,
        buttonOutlineBorderHover: s.backgroundInverse,
        buttonOutlineBorderPressed: s.foregroundPrimary,
        buttonOutlineBorderDisabled: s.borderDisabled,
        buttonOutlineFocusFocus: s.brandBorderDefault,
        buttonPrimaryBackgroundDefault: s.brandBackgroundDefault,
        buttonPrimaryBackgroundHover: s.brandBackgroundHover,
        buttonPrimaryBackgroundPressed: s.brandBackgroundPressed,
        buttonPrimaryBackgroundDisabled: s.surfaceDisabled,
        buttonPrimaryForegroundDefault: s.foregroundInverse,
        buttonPrimaryForegroundDisabled: s.foregroundDisabled,
        buttonPrimaryForegroundHover: s.foregroundInverse,
        buttonPrimaryBorderDefault: s.brandBorderDefault,
        buttonPrimaryBorderHover: s.brandBorderHover,
        buttonPrimaryBorderPressed: s.brandBorderPressed,
        buttonPrimaryBorderDisabled: s.borderDisabled,
        buttonPrimaryFocusFocus: s.brandBorderDefault,
        buttonSecondaryBackgroundDefault: s.backgroundInverse,
        buttonSecondaryBackgroundHover: s.brandForegroundDefault,
        buttonSecondaryBackgroundPressed: s.foregroundPrimary,
        buttonSecondaryBackgroundDisabled: s.surfaceDisabled,
        buttonSecondaryForegroundDefault: s.foregroundInverse,
        buttonSecondaryForegroundDisabled: s.foregroundDisabled,
        buttonSecondaryBorderDefault: s.backgroundInverse,
        buttonSecondaryBorderHover: s.surfaceInverse,
        buttonSecondaryBorderPressed: s.foregroundPrimary,
        buttonSecondaryBorderDisabled: s.borderDisabled,
        buttonSecondaryFocusFocus: s.brandBorderDefault,
        buttonLinkForegroundDefault: s.foregroundPrimary,
        buttonLinkForegroundHover: s.brandForegroundDefault,
        buttonLinkForegroundPressed: s.brandForegroundPressed,
        buttonLinkForegroundDisabled: s.foregroundDisabled,
        buttonLinkFocusFocus: s.brandBorderDefault,
        buttonDestructiveBackgroundDefault: s.statusErrorDefault,
        buttonDestructiveBackgroundHover: s.statusErrorForeground,
        buttonDestructiveBackgroundPressed: s.statusErrorForeground,
        buttonDestructiveBackgroundDisabled: s.surfaceDisabled,
        buttonDestructiveForegroundDefault: s.statusErrorOnStatus,
        buttonDestructiveForegroundDisabled: s.foregroundDisabled,
        buttonDestructiveBorderDefault: s.statusErrorDefault,
        buttonDestructiveBorderHover: s.statusErrorForeground,
        buttonDestructiveBorderPressed: s.statusErrorForeground,
        buttonDestructiveBorderDisabled: s.borderDisabled,
        buttonDestructiveFocusFocus: s.statusErrorDefault,
        buttonDisabledBackgroundDefault: s.surfacePressed,
        buttonDisabledForegroundDefault: s.foregroundDisabled,
        formColor: const Color(0xFFFFFFFF),
        formDefaultBackground: s.surfaceDefault,
        formDefaultBorder: s.borderDefault,
        formDefaultText: s.foregroundPrimary,
        formDefaultPlaceholder: s.foregroundPlaceholder,
        formDefaultLabel: s.foregroundPrimary,
        formDefaultRequired: s.statusErrorDefault,
        formDefaultHelper: s.foregroundTertiary,
        formDefaultIcon: s.foregroundSecondary,
        formFocusFilledBackground: s.surfaceDefault,
        formFocusFilledBorder: s.brandBorderDefault,
        formFocusFilledText: s.foregroundPrimary,
        formFocusFilledPlaceholder: s.foregroundPlaceholder,
        formFocusFilledLabel: s.foregroundPrimary,
        formFocusFilledRequired: s.statusErrorDefault,
        formFocusFilledHelper: s.foregroundTertiary,
        formFocusFilledIcon: s.foregroundSecondary,
        formFocusFilledFocusRing: s.brandBackgroundMuted,
        formSuccessBackground: s.surfaceDefault,
        formSuccessBorder: s.statusSuccessDefault,
        formSuccessText: s.foregroundPrimary,
        formSuccessPlaceholder: s.foregroundPlaceholder,
        formSuccessLabel: s.foregroundPrimary,
        formSuccessRequired: s.statusErrorDefault,
        formSuccessHelper: s.statusSuccessForeground,
        formSuccessIcon: s.statusSuccessDefault,
        formErrorBackground: s.surfaceDefault,
        formErrorBorder: s.statusErrorDefault,
        formErrorText: s.foregroundPrimary,
        formErrorPlaceholder: s.foregroundPlaceholder,
        formErrorLabel: s.foregroundPrimary,
        formErrorRequired: s.statusErrorDefault,
        formErrorHelper: s.statusErrorForeground,
        formErrorIcon: s.statusErrorDefault,
        formDisabledBackground: s.surfaceDisabled,
        formDisabledBorder: s.borderDisabled,
        formDisabledText: s.foregroundDisabled,
        formDisabledPlaceholder: s.foregroundDisabled,
        formDisabledLabel: s.foregroundDisabled,
        formDisabledRequired: s.foregroundDisabled,
        formDisabledHelper: s.foregroundDisabled,
        formDisabledIcon: s.foregroundDisabled,
        toastSuccessBackground: s.statusSuccessBackground,
        toastSuccessBorder: s.statusSuccessBorder,
        toastSuccessTitle: s.foregroundPrimary,
        toastSuccessDescription: s.foregroundSecondary,
        toastSuccessStatusIcon: s.statusSuccessDefault,
        toastSuccessStatusIconForeground: s.statusSuccessOnStatus,
        toastSuccessCloseIcon: s.foregroundTertiary,
        toastErrorBackground: s.statusErrorBackground,
        toastErrorBorder: s.statusErrorBorder,
        toastErrorTitle: s.foregroundPrimary,
        toastErrorDescription: s.foregroundSecondary,
        toastErrorStatusIcon: s.statusErrorDefault,
        toastErrorStatusIconForeground: s.statusErrorOnStatus,
        toastErrorCloseIcon: s.foregroundTertiary,
        toastWarningBackground: s.statusWarningBackground,
        toastWarningBorder: s.statusWarningBorder,
        toastWarningTitle: s.foregroundPrimary,
        toastWarningDescription: s.foregroundSecondary,
        toastWarningStatusIcon: s.statusWarningDefault,
        toastWarningStatusIconForeground: s.statusWarningOnStatus,
        toastWarningCloseIcon: s.foregroundTertiary,
        toastInformationBackground: s.statusInformationBackground,
        toastInformationBorder: s.statusInformationBorder,
        toastInformationTitle: s.foregroundPrimary,
        toastInformationDescription: s.foregroundSecondary,
        toastInformationStatusIcon: s.statusInformationDefault,
        toastInformationStatusIconForeground: s.statusInformationOnStatus,
        toastInformationCloseIcon: s.foregroundTertiary,
        checkboxUncheckedBackground: s.surfaceDefault,
        checkboxUncheckedBorder: s.borderInverse,
        checkboxCheckedBackground: s.brandBackgroundDefault,
        checkboxCheckedBorder: s.borderInverse,
        checkboxCheckedIcon: s.foregroundOnBrand,
        radioUnselectedBackground: s.surfaceDefault,
        radioUnselectedBorder: s.borderInverse,
        radioSelectedBackground: s.brandBorderDefault,
        radioSelectedBorder: s.borderInverse,
        // The design draws this as a hole punched through the brand disc, so
        // what shows is the surface behind it. NOT foregroundOnBrand: that is
        // a near-black (see PrimaryButton's note on the same trap), which put
        // a black dot inside the orange circle.
        radioSelectedIcon: s.surfaceDefault,
        toggleOffTrack: s.surfaceDisabled,
        toggleOffThumb: s.foregroundDisabled,
        toggleOnTrack: s.brandBackgroundDefault,
        toggleOnThumb: s.brandForegroundOnBrand,
      );
}
