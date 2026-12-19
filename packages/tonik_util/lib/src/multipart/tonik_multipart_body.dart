import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:meta/meta.dart';

/// One ordered part in a [TonikMultipartBody].
@immutable
final class const TonikMultipartPart._({
  /// The multipart form field name.
  required final String name,

  /// The encoded body bytes for this part.
  required final List<int> bytes,

  /// The media type emitted for this part.
  required final String contentType,

  /// Additional headers emitted for this part.
  required final Map<String, String> headers,

  /// The optional uploaded filename.
  final String? filename,
}) {
  /// Creates a part.
  ///
  /// [bytes] and [headers] are copied, so later changes to them have no
  /// effect.
  factory({
    required String name,
    required List<int> bytes,
    required String contentType,
    String? filename,
    Map<String, String> headers = const {},
  }) => TonikMultipartPart._(
    name: name,
    bytes: List.unmodifiable(bytes),
    contentType: contentType,
    filename: filename,
    headers: Map.unmodifiable(headers),
  );
}

/// A transport-neutral, fully encoded multipart request body.
@immutable
final class TonikMultipartBody._(
  /// The ordered multipart parts.
  final List<TonikMultipartPart> parts, {

  /// The boundary separating the encoded parts.
  required final String boundary,
}) {
  /// Creates a body from [parts].
  ///
  /// When [boundary] is null, a random one is generated.
  new(List<TonikMultipartPart> parts, {String? boundary})
    : this._(List.unmodifiable(parts), boundary: boundary ?? _newBoundary());

  /// Throws a [FormatException] when [boundary] is empty, longer than 70
  /// characters, or contains a line break.
  this {
    _validateBoundary(boundary);
  }

  static final Random _random = Random();
  static const _boundaryCharacters =
      '0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ';

  /// The request Content-Type value, including [boundary].
  String get contentType => 'multipart/form-data; boundary=$boundary';

  /// The complete RFC 7578 request body.
  late final List<int> bodyBytes = _encode();

  List<int> _encode() {
    final bytes = BytesBuilder(copy: false);
    for (final part in parts) {
      _validatePart(part);
      bytes
        ..add(ascii.encode('--$boundary\r\n'))
        ..add(utf8.encode(_partHeaders(part)))
        ..add(part.bytes)
        ..add(const [13, 10]);
    }
    bytes.add(ascii.encode('--$boundary--\r\n'));
    return bytes.takeBytes();
  }

  String _partHeaders(TonikMultipartPart part) {
    final filename = part.filename == null
        ? ''
        : '; filename="${_browserEncode(part.filename!)}"';
    final buffer = StringBuffer()
      ..writeln(
        'content-disposition: form-data; '
        'name="${_browserEncode(part.name)}"$filename\r',
      )
      ..writeln('content-type: ${part.contentType}\r');
    for (final entry in part.headers.entries) {
      buffer.writeln('${entry.key}: ${entry.value}\r');
    }
    buffer.writeln('\r');
    return buffer.toString();
  }

  static void _validateBoundary(String boundary) {
    if (boundary.isEmpty ||
        boundary.length > 70 ||
        boundary.contains('\r') ||
        boundary.contains('\n')) {
      throw FormatException('Invalid multipart boundary: $boundary');
    }
  }

  static void _validatePart(TonikMultipartPart part) {
    _validateHeaderValue('content-type', part.contentType);
    for (final entry in part.headers.entries) {
      if (!_headerName.hasMatch(entry.key)) {
        throw FormatException('Invalid multipart header name: ${entry.key}');
      }
      _validateHeaderValue(entry.key, entry.value);
    }
  }

  static final RegExp _headerName = RegExp(r"^[!#$%&'*+.^_`|~0-9A-Za-z-]+$");

  static void _validateHeaderValue(String name, String value) {
    if (value.contains('\r') || value.contains('\n')) {
      throw FormatException('Invalid line break in multipart header $name');
    }
  }

  static String _browserEncode(String value) => value
      .replaceAll(r'\', r'\\')
      .replaceAll(RegExp(r'\r\n|\r|\n'), '%0D%0A')
      .replaceAll('"', '%22');

  static String _newBoundary() {
    final suffix = List.generate(
      48,
      (_) => _boundaryCharacters[_random.nextInt(_boundaryCharacters.length)],
    ).join();
    return 'tonik-$suffix';
  }
}
