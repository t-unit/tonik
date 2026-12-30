import 'package:collection/collection.dart';

/// Compares records by the content of the lists and maps they contain.
///
/// Dart compares a list inside a record by identity, so two records with equal
/// lists are not `==`. Use this as the base of a [DeepCollectionEquality].
class const TupleEquality(
  /// Lists the fields of a record, or returns `null` for any other value.
  final List<Object?>? Function(Object? value) fieldsOf,
) implements Equality<Object?> {
  /// Creates an equality for the records that [fieldsOf] knows.
  this;

  @override
  bool equals(Object? e1, Object? e2) {
    final fields1 = fieldsOf(e1);
    final fields2 = fieldsOf(e2);
    if (fields1 == null || fields2 == null) return e1 == e2;
    return DeepCollectionEquality(this).equals(fields1, fields2);
  }

  @override
  int hash(Object? e) {
    final fields = fieldsOf(e);
    if (fields == null) return e.hashCode;
    return DeepCollectionEquality(this).hash(fields);
  }

  @override
  bool isValidKey(Object? o) => true;
}
