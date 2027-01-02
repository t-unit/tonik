part of 'request_body.dart';

/// Decides how the multipart property [name] is sent.
final class const _PartSerializationResolver({
  /// The property name in error messages.
  required final String name,
  required final PartEncoding? encoding,
}) {
  PartSerialization resolve(Model model) {
    final resolved = model.resolved;
    return switch (resolved) {
      BinaryModel() || Base64Model() => _file,
      ListModel() ||
      TupleModel() ||
      MapModel() ||
      ClassModel() ||
      CompositeModel() when encoding?.style == EncodingStyle.deepObject =>
        const DeepObjectPart(),
      ListModel() => _list(resolved),
      TupleModel() => _tuple(resolved),
      MapModel() when _isStyled && !_hasTextForm(resolved.valueModel) =>
        // The generator rejects the values, whatever the style is.
        _styled,
      MapModel() => _object,
      NeverModel() => _never,
      AnyModel() when !_isStyled && _contentType == ContentType.text => _text,
      AnyModel() => _json,
      CompositeModel() when !_isObject(resolved) => _union,
      ClassModel() || CompositeModel() => _object,
      PrimitiveModel() ||
      EnumModel() => _contentType == ContentType.json ? _json : _text,
      NamedModel() => UnsupportedPart(
        reason: "Cannot encode cyclic AliasModel property '$name'.",
      ),
    };
  }

  bool get _isStyled => encoding?.isStyleBased ?? false;

  bool get _explode => encoding?.explode ?? true;

  ContentType? get _contentType => encoding?.contentType;

  String get _delimiter => switch (encoding?.style) {
    EncodingStyle.pipeDelimited => '|',
    EncodingStyle.spaceDelimited => ' ',
    _ => ',',
  };

  PartSerialization get _json =>
      JsonPart(contentType: encoding?.wireContentType ?? 'application/json');

  PartSerialization get _text =>
      TextPart(contentType: encoding?.wireContentType ?? 'text/plain');

  PartSerialization get _file => FilePart(
    contentType: encoding?.wireContentType ?? 'application/octet-stream',
  );

  PartSerialization get _styled =>
      StyledPart(explode: _explode, delimiter: _delimiter);

  PartSerialization get _urlEncoded => UrlEncodedPart(
    contentType:
        encoding?.wireContentType ?? 'application/x-www-form-urlencoded',
  );

  PartSerialization get _never => UnsupportedPart(
    reason:
        "Cannot encode NeverModel property '$name' - this type does not "
        'permit any value.',
  );

  PartSerialization get _object {
    if (_isStyled) {
      return _explode && _delimiter != ','
          ? UnsupportedPart(
              reason:
                  '${encoding!.style!.name} encoding of objects with '
                  'explode: true is not defined by the specification '
                  '(property: $name).',
            )
          : _styled;
    }
    return _contentType == ContentType.form ? _urlEncoded : _json;
  }

  /// Only the running app knows whether the value is an object.
  PartSerialization get _union {
    if (_isStyled) return _styled;
    return switch (_contentType) {
      ContentType.text => _text,
      ContentType.form => _urlEncoded,
      _ => _json,
    };
  }

  PartSerialization _list(ListModel model) {
    final content = model.content.resolved;
    switch (content) {
      case ListModel():
        return UnsupportedPart(
          reason:
              'Arrays of arrays are not supported for multipart encoding '
              '(property: $name).',
        );
      case TupleModel():
        return UnsupportedPart(
          reason:
              'Arrays of tuples are not supported for multipart encoding '
              '(property: $name).',
        );
      case AliasModel():
        return UnsupportedPart(
          reason:
              'Cannot encode cyclic AliasModel list items for multipart '
              "property '$name'.",
        );
      case BinaryModel() || Base64Model():
        return RepeatedPart(item: _file);
      default:
        break;
    }
    if (!_isStyled && !_isItemContentType) {
      return UnsupportedPart(
        reason:
            'Unsupported contentType "${encoding!.rawContentType ?? ''}" '
            'for array multipart property "$name". Only application/json '
            'is supported for content-based array serialization.',
      );
    }
    final item = _item(content);
    return item is TextPart && !_explode
        ? JoinedPart(delimiter: _delimiter)
        : RepeatedPart(item: item);
  }

  PartSerialization _tuple(TupleModel model) {
    if (model.itemModels.any((item) => item.resolved is NeverModel)) {
      return _never;
    }
    if (_isStyled) {
      if (model.itemModels.every(_hasTextForm)) {
        return _explode
            ? const RepeatedPart(item: TextPart(contentType: null))
            : JoinedPart(delimiter: _delimiter);
      }
      if (!_explode) {
        return UnsupportedPart(
          reason:
              'Tuples with complex positions cannot be encoded as text in '
              'multipart property "$name".',
        );
      }
    }
    if (!_isItemContentType) {
      return UnsupportedPart(
        reason:
            'Unsupported contentType "${encoding!.rawContentType ?? ''}" '
            'for tuple multipart property "$name".',
      );
    }
    PartSerialization position(Model item) =>
        item.resolved is AnyModel && _isStyled ? _json : _item(item.resolved);
    return TuplePart(
      elements: List.unmodifiable([
        for (final element in model.elements) position(element.model),
      ]),
      rest: switch (model.rest) {
        final rest? => position(rest),
        null => null,
      },
    );
  }

  bool get _isItemContentType => switch (_contentType) {
    null || ContentType.json || ContentType.bytes || ContentType.text => true,
    _ => false,
  };

  PartSerialization _item(Model item) {
    final text = _isStyled ? const TextPart(contentType: null) : _text;
    final prefersText = _isStyled || _contentType == ContentType.text;
    return switch (item) {
      BinaryModel() || Base64Model() => _file,
      PrimitiveModel() || EnumModel() || NeverModel() =>
        _contentType == ContentType.json || _contentType == ContentType.bytes
            ? _json
            : text,
      AnyModel() when prefersText => text,
      CompositeModel() when prefersText && !_isObject(item) => text,
      _ => _json,
    };
  }
}

bool _isObject(Model model) =>
    model is ClassModel ||
    (model is AllOfModel && model.encodingShape != EncodingShape.simple);

/// Whether [model] is always a single value that can be written as text.
bool _hasTextForm(Model model) => switch (model.resolved) {
  EncodedTextModel() => true,
  BinaryModel() => false,
  PrimitiveModel() || EnumModel() || AnyModel() => true,
  _ => false,
};
