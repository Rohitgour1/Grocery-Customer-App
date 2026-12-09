import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:project/helper/utils/labelKeys.dart';
import 'package:project/helper/utils/userMessage.dart';

void main() {
  group('replacementLabelFor', () {
    test('hides Dart type and null errors', () {
      for (final String text in [
        "type 'Null' is not a subtype of type 'String'",
        "_TypeError: type 'List<dynamic>' is not a subtype of type 'Map<String, dynamic>'",
        'Null check operator used on a null value',
        "LateInitializationError: Field 'name' has not been initialized.",
        'FormatException: Unexpected character (at character 1)',
        "NoSuchMethodError: The method '[]' was called on null.",
        "Instance of 'ApiException'",
      ]) {
        expect(replacementLabelFor(text), somethingWentWrongLabel, reason: text);
      }
    });

    test('maps network failures to the internet message', () {
      for (final String text in [
        'SocketException: Failed host lookup: egrocer.thewrteam.in',
        'ClientException with SocketException: Connection reset by peer',
        'no_internet_connection',
        'Exception: TimeoutException after 0:00:30.000000',
      ]) {
        expect(replacementLabelFor(text), checkInternetLabel, reason: text);
      }
    });

    test('leaves backend copy alone', () {
      for (final String text in [
        'Order Placed Successfully',
        'All items removed from users cart successfully',
        'Error: this promo code has expired',
        'Exception: Order not found',
        'Something Went Wrong',
      ]) {
        expect(replacementLabelFor(text), isNull, reason: text);
      }
    });
  });

  test('cleanErrorText keeps the message inside Exception', () {
    expect(cleanErrorText('Exception: Order not found'), 'Order not found');
    expect(cleanErrorText('  Order Placed  '), 'Order Placed');
  });

  test('looksLikeLabelKey only matches raw snake_case keys', () {
    expect(looksLikeLabelKey('something_went_wrong'), isTrue);
    expect(looksLikeLabelKey('no_internet_connection'), isTrue);
    expect(looksLikeLabelKey('Something Went Wrong'), isFalse);
    expect(looksLikeLabelKey('success'), isFalse);
  });

  test('errorLabelFor sorts thrown errors', () {
    expect(errorLabelFor(const SocketException('offline')), checkInternetLabel);
    expect(errorLabelFor(TimeoutException('slow')), checkInternetLabel);
    expect(errorLabelFor(http.ClientException('reset')), checkInternetLabel);
    expect(errorLabelFor(const FormatException('bad json')), somethingWentWrongLabel);
    expect(errorLabelFor(StateError('bad state')), somethingWentWrongLabel);
  });
}
