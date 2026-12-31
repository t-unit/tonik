import 'dart:convert';

import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:immutable_collections_api/immutable_collections_api.dart';
import 'package:test/test.dart';
import 'package:tonik_util/tonik_util.dart';

void main() {
  test(
    'inherited form encoding reads an immutable array from the model hook',
    () {
      const ObjectParameterEncodable value = ItemSummary(
        id: 1,
        name: 'item',
        categories: IListConst(['a,b', 'c']),
      );
      expect(
        value.toForm(
          'filter',
          explode: true,
          allowEmpty: false,
          textEncoding: utf8,
        ),
        [
          (name: 'id', value: '1'),
          (name: 'name', value: 'item'),
          (name: 'categories', value: 'a%2Cb,c'),
        ],
      );
    },
  );

  test('inherited encoding reads immutable additional properties', () {
    const ObjectParameterEncodable value = BucketWithExtras(
      label: 'primary',
      additionalProperties: IMapConst({'x': 1}),
    );
    expect(
      value.toSimple(explode: true, allowEmpty: false),
      'label=primary,x=1',
    );
  });

  group('Filters — collection const defaults under immutableCollections', () {
    test('defaults are IListConst / IMapConst typed', () {
      const value = Filters();
      expect(value.tags, isA<IListConst<String>>());
      expect(value.counts, isA<IMapConst<String, int>>());
      expect(value.raw, isA<IMapConst<String, Object?>>());
    });

    test('defaults carry the expected values', () {
      const value = Filters();
      expect(value.tags!.unlock, <String>['new', 'featured']);
      expect(value.counts!.unlock, <String, int>{'x': 1, 'y': 2});
      expect(value.raw!.unlock, <String, Object?>{
        'any': 'value',
        'nested': <Object?>[1, 2, 3],
      });
    });

    test('public static const exposes default value', () {
      expect(Filters.tagsDefault, isA<IListConst<String>>());
      expect(Filters.countsDefault, isA<IMapConst<String, int>>());
      expect(Filters.rawDefault, isA<IMapConst<String, Object?>>());
    });

    test('defaults are identical-by-reference across instances', () {
      const a = Filters();
      const b = Filters();
      expect(identical(a.tags, b.tags), isTrue);
      expect(identical(a.counts, b.counts), isTrue);
      expect(identical(a.raw, b.raw), isTrue);
    });

    test('static const default is identical to constructor-default field', () {
      const value = Filters();
      expect(identical(value.tags, Filters.tagsDefault), isTrue);
      expect(identical(value.counts, Filters.countsDefault), isTrue);
      expect(identical(value.raw, Filters.rawDefault), isTrue);
    });

    test('fromJson with empty map yields the defaults', () {
      final value = Filters.fromJson(const <String, Object?>{});
      expect(value.tags!.unlock, <String>['new', 'featured']);
      expect(value.counts!.unlock, <String, int>{'x': 1, 'y': 2});
      expect(value.raw!.unlock, <String, Object?>{
        'any': 'value',
        'nested': <Object?>[1, 2, 3],
      });
    });

    test('fromJson supplied keys override defaults', () {
      final value = Filters.fromJson(const <String, Object?>{
        'tags': <Object?>['custom'],
        'counts': <String, Object?>{'z': 9},
      });
      expect(value.tags!.unlock, <String>['custom']);
      expect(value.counts!.unlock, <String, int>{'z': 9});
    });

    test('round-trip: fromJson(toJson(...)) yields an equal instance', () {
      const original = Filters();
      final encoded = original.toJson()! as Map<String, Object?>;
      final decoded = Filters.fromJson(encoded);
      expect(decoded, original);
    });
  });

  group('DefaultedArrays.fromSimple', () {
    test('uses the default for a missing string array', () {
      final value = DefaultedArrays.fromSimple('ratings=1,2', explode: true);
      expect(value.tags, const IListConst(['news']));
      expect(value.ratings, IList(const [1, 2]));
    });

    test('uses the default for a missing integer array', () {
      final value = DefaultedArrays.fromSimple(
        'tags=sports,weather',
        explode: true,
      );
      expect(value.tags, IList(const ['sports', 'weather']));
      expect(value.ratings, const IListConst([3, 5]));
    });
  });

  group('BucketHolder — ClassModel default with additionalProperties under '
      'immutableCollections', () {
    test('the static-getter default decodes the named property and populates '
        'the typed IMap<String,int> AP field correctly', () {
      final bucket = BucketHolder.bucketDefault;
      expect(bucket.label, 'primary');
      expect(bucket.additionalProperties, isA<IMap<String, int>>());
      expect(bucket.additionalProperties.unlock, <String, int>{'x': 1, 'y': 2});
    });

    test('fromJson with missing key falls through to the bucket default', () {
      final value = BucketHolder.fromJson(const <String, Object?>{});
      expect(value.bucket!.label, 'primary');
      expect(value.bucket!.additionalProperties.unlock, <String, int>{
        'x': 1,
        'y': 2,
      });
    });

    test('AP field type is IMap<String,int>, not Map<String,int>', () {
      const value = BucketWithExtras();
      expect(value.additionalProperties, isA<IMap<String, int>>());
    });
  });
}
