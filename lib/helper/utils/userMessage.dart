import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:project/helper/utils/labelKeys.dart';

final RegExp _networkText = RegExp(
  r'SocketException|ClientException|HandshakeException|TimeoutException|'
  r'Failed host lookup|Connection (refused|reset|closed)|'
  r'Network is unreachable|no_internet_connection',
);

final RegExp _dartDiagnosticText = RegExp(
  r"is not a subtype of type|Null check operator used on a null value|"
  r"NoSuchMethodError|LateInitializationError|RangeError \(|FormatException|"
  r"^_?TypeError|^Bad state: |Invalid argument\(s\)|Instance of '|"
  r"PlatformException\(|MissingPluginException",
);

final RegExp _labelKeyText = RegExp(r'^[a-z][a-z0-9]*(_[a-z0-9]+)+$');

/// Drops the `Exception: ` prefix Dart adds, keeping the message inside it.
String cleanErrorText(String text) {
  String cleaned = text.trim();
  while (cleaned.startsWith('Exception: ')) {
    cleaned = cleaned.substring('Exception: '.length).trim();
  }
  return cleaned;
}

/// The label to show instead of [text], or null when [text] is fine to show.
String? replacementLabelFor(String text) {
  final String cleaned = cleanErrorText(text);
  if (_networkText.hasMatch(cleaned)) return checkInternetLabel;
  if (_dartDiagnosticText.hasMatch(cleaned)) return somethingWentWrongLabel;
  return null;
}

bool looksLikeLabelKey(String text) => _labelKeyText.hasMatch(text.trim());

String errorLabelFor(Object error) {
  if (error is SocketException ||
      error is TimeoutException ||
      error is HandshakeException ||
      error is http.ClientException) {
    return checkInternetLabel;
  }
  return somethingWentWrongLabel;
}
