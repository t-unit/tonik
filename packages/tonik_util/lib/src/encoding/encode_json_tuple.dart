/// Builds the JSON array for a tuple that has optional positions.
///
/// [prefix] holds the already encoded value of each `prefixItems` position.
/// Positions from [minItems] on are optional. Trailing `null`s at optional
/// positions are left off when [rest] is empty. A `null` that can't be left
/// off is kept when its position is in [nullablePositions] and throws an
/// `EncodingException` otherwise, since JSON arrays can't skip a slot.
List<Object?> encodeJsonTuple(
  List<Object?> prefix, {
  required int minItems,
  Set<int> nullablePositions = const {},
  Iterable<Object?> rest = const [],
  String? context,
}) => throw UnimplementedError('encodeJsonTuple');
