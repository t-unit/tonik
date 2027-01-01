import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/model/one_of_generator.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';

void main() {
  late OneOfGenerator generator;
  late Context context;
  late ClassModel domestic;
  late ClassModel international;
  late ClassModel refund;

  final emitter = DartEmitter(useNullSafetySyntax: true);
  final format = DartFormatter(
    languageVersion: DartFormatter.latestLanguageVersion,
  ).format;

  ClassModel classWithRequiredString(String name, String propertyName) =>
      ClassModel(
        name: name,
        properties: [
          Property(
            name: propertyName,
            model: StringModel(context: context),
            isRequired: true,
            isNullable: false,
            isDeprecated: false,
            examples: const [],
            defaultValue: null,
            isReadOnly: false,
            isWriteOnly: false,
            nameOverride: null,
            description: null,
          ),
        ],
        context: context,
        isDeprecated: false,
        examples: const [],
        nameOverride: null,
        description: null,
        unionKeys: const {},
        patternProperties: const [],
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

  String generateTransfer(List<DiscriminatedModel> members) {
    final classes = generator.generateClasses(
      OneOfModel(
        name: 'Transfer',
        models: members,
        discriminator: 'object',
        context: context,
        isDeprecated: false,
        examples: const [],
        nameOverride: null,
        description: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      ),
    );
    return format(
      Library((b) => b..body.addAll(classes)).accept(emitter).toString(),
    );
  }

  setUp(() {
    final sorter = StableModelSorter();
    generator = OneOfGenerator(
      nameManager: NameManager(
        generator: NameGenerator(),
        stableModelSorter: sorter,
      ),
      package: 'example',
      stableModelSorter: sorter,
    );
    context = Context.initial();
    domestic = classWithRequiredString('Domestic', 'routingNumber');
    international = classWithRequiredString('International', 'iban');
    refund = classWithRequiredString('Refund', 'reason');
  });

  group('when all members share a discriminator value', () {
    late String generatedCode;

    setUp(() {
      generatedCode = generateTransfer([
        (discriminatorValue: 'transfer', model: domestic),
        (discriminatorValue: 'transfer', model: international),
      ]);
    });

    test('fromJson tries each member', () {
      const expectedMethod = '''
        factory Transfer.fromJson(Object? json) {
          try {
            return TransferDomestic(Domestic.fromJson(json));
          } on Object catch (_) {}
          try {
            return TransferInternational(International.fromJson(json));
          } on Object catch (_) {}
          throw JsonDecodingException(r'Invalid JSON for Transfer');
        }
''';

      expect(
        collapseWhitespace(generatedCode),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test('fromSimple tries each member', () {
      const expectedMethod = '''
        factory Transfer.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
          try {
            return TransferDomestic(
              Domestic.fromSimple(value, explode: explode, isHeader: isHeader),
            );
          } on DecodingException catch (_) {
          } on FormatException catch (_) {}
          try {
            return TransferInternational(
              International.fromSimple(value, explode: explode, isHeader: isHeader),
            );
          } on DecodingException catch (_) {
          } on FormatException catch (_) {}
          throw SimpleDecodingException(r'Invalid simple value for Transfer');
        }
''';

      expect(
        collapseWhitespace(generatedCode),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test('fromForm tries each member', () {
      const expectedMethod = '''
        factory Transfer.fromForm(String? value, {required bool explode}) {
          try {
            return TransferDomestic(Domestic.fromForm(value, explode: explode));
          } on DecodingException catch (_) {
          } on FormatException catch (_) {}
          try {
            return TransferInternational(
              International.fromForm(value, explode: explode),
            );
          } on DecodingException catch (_) {
          } on FormatException catch (_) {}
          throw SimpleDecodingException(r'Invalid form value for Transfer');
        }
''';

      expect(
        collapseWhitespace(generatedCode),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test('toJson still adds the shared value', () {
      const expectedMethod = r'''
        Object? toJson() {
          final (dynamic _$json, String? _$discriminator) = switch (this) {
            TransferDomestic(:final value) => (value.toJson(), r'transfer'),
            TransferInternational(:final value) => (value.toJson(), r'transfer'),
          };
          if (_$discriminator != null && _$json is Map<String, Object?>) {
            final _$map = <String, Object?>{..._$json};
            _$map.putIfAbsent(r'object', () => _$discriminator);
            return _$map;
          }
          return _$json;
        }
''';

      expect(
        collapseWhitespace(generatedCode),
        contains(collapseWhitespace(expectedMethod)),
      );
    });
  });

  group('when only some members share a discriminator value', () {
    late String generatedCode;

    setUp(() {
      generatedCode = generateTransfer([
        (discriminatorValue: 'transfer', model: domestic),
        (discriminatorValue: 'transfer', model: international),
        (discriminatorValue: 'refund', model: refund),
      ]);
    });

    test('fromJson selects only the unique member by its value', () {
      const expectedMethod = r'''
        factory Transfer.fromJson(Object? json) {
          final _$discriminator = json is Map<String, Object?>
              ? json[r'object']
              : null;
          final _$result = switch (_$discriminator) {
            r'refund' => TransferRefund(Refund.fromJson(json)),
            _ => null,
          };
          if (_$result != null) {
            return _$result;
          }
          try {
            return TransferRefund(Refund.fromJson(json));
          } on Object catch (_) {}
          try {
            return TransferDomestic(Domestic.fromJson(json));
          } on Object catch (_) {}
          try {
            return TransferInternational(International.fromJson(json));
          } on Object catch (_) {}
          throw JsonDecodingException(r'Invalid JSON for Transfer');
        }
''';

      expect(
        collapseWhitespace(generatedCode),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test('fromSimple selects only the unique member by its value', () {
      const expectedMethod = r'''
        factory Transfer.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
          if (explode && value != null && value.isNotEmpty) {
            String? _$discriminator;
            if (isHeader) {
              _$discriminator = value.findHeaderDiscriminator(r'object', {r'refund'});
            } else {
              final _$pairs = value.split(',');
              for (final pair in _$pairs) {
                final _$separator = pair.indexOf('=');
                if (_$separator >= 0) {
                  final _$key = pair.substring(0, _$separator);
                  if (_$key == r'object') {
                    _$discriminator = pair.substring(_$separator + 1);
                    break;
                  }
                }
              }
            }
            if (_$discriminator == r'refund') {
              return TransferRefund(
                Refund.fromSimple(value, explode: explode, isHeader: isHeader),
              );
            }
          }
          try {
            return TransferRefund(
              Refund.fromSimple(value, explode: explode, isHeader: isHeader),
            );
          } on DecodingException catch (_) {
          } on FormatException catch (_) {}
          try {
            return TransferDomestic(
              Domestic.fromSimple(value, explode: explode, isHeader: isHeader),
            );
          } on DecodingException catch (_) {
          } on FormatException catch (_) {}
          try {
            return TransferInternational(
              International.fromSimple(value, explode: explode, isHeader: isHeader),
            );
          } on DecodingException catch (_) {
          } on FormatException catch (_) {}
          throw SimpleDecodingException(r'Invalid simple value for Transfer');
        }
''';

      expect(
        collapseWhitespace(generatedCode),
        contains(collapseWhitespace(expectedMethod)),
      );
    });
  });
}
