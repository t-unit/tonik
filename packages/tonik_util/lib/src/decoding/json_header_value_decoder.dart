import 'dart:convert';

import 'package:tonik_util/src/decoding/decoding_exception.dart';

/// Decodes the JSON text of the response header named [context].
///
/// Throws [ResponseDecodingException] when [value] is not valid JSON.
Object? decodeJsonHeaderValue(String value, {required String context}) {
  try {
    return jsonDecode(value);
  } on FormatException catch (e) {
    final offset = e.offset == null ? '' : ' at offset ${e.offset}';
    throw ResponseDecodingException(
      'Invalid JSON in response header $context: ${e.message}$offset',
    );
  }
}
