import 'package:tonik_util/src/decoding/decoding_exception.dart';
import 'package:tonik_util/src/decoding/header_value.dart';

/// Extensions for decoding URI-encoded objects from strings.
///
/// Provides functionality to decode flat objects (key-value pairs) from
/// URI-encoded strings according to RFC 6570 URI Template specification.
/// Supports both form and simple encoding styles with explode variations.
extension ObjectDecoder on String? {
  /// Finds a recognized discriminator without validating unrelated header data.
  ///
  /// Stops at a recognized tag so the selected model validates the whole value.
  /// Malformed pairs and an unterminated quoted tail do not prevent scalar
  /// variants from decoding a value without a recognized tag.
  String? findHeaderDiscriminator(String key, Set<String> recognizedValues) {
    if (this == null) return null;
    try {
      for (final pair in headerValueTokens(this!)) {
        final separator = headerValueTokens(
          pair,
          separator: '=',
          trimWhitespace: false,
        ).first.length;
        if (separator == pair.length) continue;
        final rawValue = pair.substring(separator + 1);
        if (pair.substring(0, separator) == key &&
            recognizedValues.contains(rawValue)) {
          return rawValue;
        }
      }
    } on SimpleDecodingException catch (_) {
      // A malformed quoted tail contains no complete discriminator pair.
    }
    return null;
  }

  /// Decodes a URI-encoded object string into a map of key-value pairs.
  ///
  /// Parses a URI-encoded string containing object properties and returns
  /// a map where keys are property names and values are the decoded values.
  /// Supports both exploded and non-exploded formats, as well as list
  /// properties.
  ///
  /// ## Explode Format
  ///
  /// When [explode] is `true`, properties are encoded as `key=value` pairs
  /// separated by [explodeSeparator]:
  /// - Form style: `name=John&age=30` (separator: `&`)
  /// - Simple style: `name=John,age=30` (separator: `,`)
  /// Only the first unquoted `=` separates a header key from its value;
  /// other inputs use the first `=`. Later equals signs belong to the value.
  ///
  /// For list properties in exploded format:
  /// - `tags=foo,bar,baz` (comma-separated values for a single property)
  ///
  /// An expected key without `=` has an empty value:
  /// - `name,age=30` (name gets an empty string)
  ///
  /// ## Non-Explode Format
  ///
  /// When [explode] is `false`, properties are encoded in alternating
  /// key-value format separated by commas:
  /// - `name,John,age,30`
  ///
  /// For list properties in non-exploded format, the decoder takes at least
  /// one value, then continues until it finds an expected key that has not
  /// been used yet:
  /// - `tags,foo,bar,baz,name,John` (tags gets `foo,bar,baz`)
  /// - `tags,tags` (tags gets `tags`)
  /// - `tags,,name,John` (tags is empty)
  ///
  /// ## Parameters
  ///
  /// - [explode]: Whether the encoding uses explode format.
  /// - [explodeSeparator]: Separator between key=value pairs when exploded.
  ///   Typically `&` for form style or `,` for simple style.
  /// - [expectedKeys]: Set of property names to decode. Additional keys
  ///   in the input are ignored for forward compatibility.
  /// - [listKeys]: Subset of [expectedKeys] that contain list values.
  ///   These properties will consume comma-separated values.
  /// - [context]: Optional context string included in error messages
  ///   to help identify where decoding failed.
  /// - [isHeader]: Treat separators outside quotes as header boundaries,
  ///   removing surrounding spaces and tabs while preserving quoted text.
  /// - [percentDecodeKeys]: Decode URI escapes, and `+` as a space, in keys and
  ///   list-key lookahead.
  ///   Set to false for simple-style input. Header keys always remain literal.
  ///
  /// ## Returns
  ///
  /// A map of property names to their decoded string values. List values
  /// are returned as comma-separated strings.
  ///
  /// ## Throws
  ///
  /// - [InvalidFormatException] if the input is null or empty.
  /// - [InvalidFormatException] if the format is invalid (e.g., a token
  ///   without `=` in exploded format that follows no list and no additional
  ///   key, odd number of parts in non-exploded format without lists, or
  ///   missing value after a key).
  ///
  /// ## Examples
  ///
  /// ```dart
  /// // Form style exploded
  /// 'name=John&age=30'.decodeObject(
  ///   explode: true,
  ///   explodeSeparator: '&',
  ///   expectedKeys: {'name', 'age'},
  ///   listKeys: {},
  /// );
  /// // Returns: {'name': 'John', 'age': '30'}
  ///
  /// // Simple style with list
  /// 'tags,foo,bar,baz,name,Test'.decodeObject(
  ///   explode: false,
  ///   explodeSeparator: ',',
  ///   expectedKeys: {'tags', 'name'},
  ///   listKeys: {'tags'},
  /// );
  /// // Returns: {'tags': 'foo,bar,baz', 'name': 'Test'}
  /// ```
  Map<String, String> decodeObject({
    required bool explode,
    required String explodeSeparator,
    required Set<String> expectedKeys,
    required Set<String> listKeys,
    bool captureAdditionalKeys = false,
    bool isHeader = false,
    bool percentDecodeKeys = true,
    String? context,
  }) {
    if (this == null || this!.isEmpty) {
      throw InvalidFormatException(
        value: '',
        format:
            'non-empty object string${context != null ? ' for $context' : ''}',
      );
    }

    final values = <String, String>{};

    if (explode) {
      _parseExploded(
        this!,
        explodeSeparator,
        expectedKeys,
        listKeys,
        values,
        context,
        captureAdditionalKeys,
        isHeader,
        percentDecodeKeys && !isHeader,
      );
    } else {
      _parseNonExploded(
        this!,
        expectedKeys,
        listKeys,
        values,
        context,
        captureAdditionalKeys,
        isHeader,
        percentDecodeKeys && !isHeader,
      );
    }

    return values;
  }

  /// Parses exploded format where properties are encoded as key=value pairs.
  ///
  /// Splits the input by [separator] and processes each key=value pair.
  /// For list properties, supports both repeated keys (e.g., `a=1&a=2&a=3`)
  /// and comma-separated values (e.g., `a=1,2,3`).
  /// After a list property, tokens without `=` continue the list. After a
  /// captured additional key, they continue its value. Elsewhere, an expected
  /// key without `=` has an empty value.
  void _parseExploded(
    String value,
    String separator,
    Set<String> expectedKeys,
    Set<String> listKeys,
    Map<String, String> result,
    String? context,
    bool captureAdditionalKeys,
    bool isHeader,
    bool percentDecodeKeys,
  ) {
    final pairs = isHeader
        ? splitHeaderValue(value, separator: separator)
        : value.split(separator);

    // The additional key whose value the next tokens without `=` continue.
    String? openAdditionalKey;

    var i = 0;
    while (i < pairs.length) {
      final pair = pairs[i];
      final separator = isHeader
          ? headerValueTokens(
              pair,
              separator: '=',
              trimWhitespace: false,
            ).first.length
          : pair.indexOf('=');

      final isBareKey = separator < 0 || separator == pair.length;
      final rawKey = isBareKey ? pair : pair.substring(0, separator);
      String key;
      try {
        key = percentDecodeKeys ? Uri.decodeQueryComponent(rawKey) : rawKey;
      } on Object {
        if (isBareKey && openAdditionalKey != null) {
          // The token continues a value, so it need not be a valid key.
          key = rawKey;
        } else if (isBareKey && !captureAdditionalKeys) {
          i++;
          continue;
        } else {
          throw InvalidFormatException(
            value: rawKey,
            format:
                'URI-encoded object key'
                '${context != null ? ' in $context' : ''}',
          );
        }
      }

      if (isBareKey) {
        if (expectedKeys.contains(key)) {
          // The token may be a stray item of an undeclared list, so it must not
          // replace a value that was already decoded.
          result.putIfAbsent(key, () => '');
          openAdditionalKey = null;
        } else if (openAdditionalKey != null) {
          result[openAdditionalKey] = '${result[openAdditionalKey]},$pair';
        } else if (captureAdditionalKeys) {
          throw InvalidFormatException(
            value: pair,
            format: 'key=value pair${context != null ? ' in $context' : ''}',
          );
        }
        i++;
        continue;
      }

      final rawValue = pair.substring(separator + 1);

      if (!expectedKeys.contains(key)) {
        if (captureAdditionalKeys) {
          // The schema of an additional key is unknown here, so it may be a
          // list that is sent as a repeated key.
          result[key] = result.containsKey(key)
              ? '${result[key]},$rawValue'
              : rawValue;
          openAdditionalKey = key;
        }
        i++;
        continue;
      }

      openAdditionalKey = null;

      if (listKeys.contains(key)) {
        final listParts = <String>[rawValue];

        i++;
        while (i < pairs.length) {
          final nextPair = pairs[i];
          final startsPair = isHeader
              ? headerValueTokens(
                      nextPair,
                      separator: '=',
                      trimWhitespace: false,
                    ).first.length <
                    nextPair.length
              : nextPair.contains('=');
          if (startsPair) {
            break;
          }

          listParts.add(nextPair);
          i++;
        }

        if (result.containsKey(key)) {
          result[key] = '${result[key]},${listParts.join(',')}';
        } else {
          result[key] = listParts.join(',');
        }
      } else {
        result[key] = rawValue;
        i++;
      }
    }
  }

  /// Parses non-exploded format with alternating key-value pairs.
  ///
  /// Splits the input by comma and processes pairs in sequence:
  /// key,value,key,value.
  /// For list properties, takes at least one value, then continues until an
  /// expected key that has not been used yet is found.
  /// This handles the ambiguity where comma could be a separator or part
  /// of a list.
  void _parseNonExploded(
    String value,
    Set<String> expectedKeys,
    Set<String> listKeys,
    Map<String, String> result,
    String? context,
    bool captureAdditionalKeys,
    bool isHeader,
    bool percentDecodeKeys,
  ) {
    final parts = isHeader ? splitHeaderValue(value) : value.split(',');

    var i = 0;
    while (i < parts.length) {
      final rawKey = parts[i];
      final key = percentDecodeKeys ? Uri.decodeQueryComponent(rawKey) : rawKey;

      if (!expectedKeys.contains(key)) {
        if (captureAdditionalKeys) {
          if (i + 1 >= parts.length) {
            throw InvalidFormatException(
              value: key,
              format:
                  'alternating key-value format with value after '
                  'key${context != null ? ' in $context' : ''}',
            );
          }
          result[key] = parts[i + 1];
        }
        i += 2;
        continue;
      }

      i++;

      if (i >= parts.length) {
        throw InvalidFormatException(
          value: key,
          format:
              'alternating key-value format with value after '
              'key${context != null ? ' in $context' : ''}',
        );
      }

      if (listKeys.contains(key)) {
        final listValues = <String>[];

        while (i < parts.length) {
          final potentialValue = parts[i];
          final decodedPotentialValue = percentDecodeKeys
              ? Uri.decodeQueryComponent(potentialValue)
              : potentialValue;

          // Encoders write an empty list as an empty value, and object keys are
          // unique. A first item or an already used name is never a new key.
          if (listValues.isNotEmpty &&
              decodedPotentialValue != key &&
              !result.containsKey(decodedPotentialValue) &&
              expectedKeys.contains(decodedPotentialValue)) {
            break;
          }

          listValues.add(potentialValue);
          i++;
        }

        result[key] = listValues.join(',');
      } else {
        final rawValue = parts[i];

        result[key] = rawValue;
        i++;
      }
    }
  }
}
