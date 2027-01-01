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
  late ClassModel card;
  late ClassModel bankAccount;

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

  List<Class> generatePayment(
    List<DiscriminatedModel> members, {
    required String? discriminator,
  }) => generator.generateClasses(
    OneOfModel(
      name: 'Payment',
      models: members,
      discriminator: discriminator,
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

  String emit(List<Class> classes) => format(
    Library((b) => b..body.addAll(classes)).accept(emitter).toString(),
  );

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
    card = classWithRequiredString('Card', 'number');
    bankAccount = classWithRequiredString('BankAccount', 'iban');
  });

  group('when a member is repeated', () {
    late List<Class> classes;
    late String generatedCode;

    setUp(() {
      classes = generatePayment([
        (discriminatorValue: null, model: card),
        (discriminatorValue: null, model: bankAccount),
        (discriminatorValue: null, model: card),
      ], discriminator: null);
      generatedCode = emit(classes);
    });

    test('each distinct member gets one variant class', () {
      expect(classes.map((c) => c.name), [
        'Payment',
        'PaymentCard',
        'PaymentBankAccount',
      ]);
    });

    test('fromJson tries each distinct member once', () {
      const expectedMethod = '''
        factory Payment.fromJson(Object? json) {
          try {
            return PaymentBankAccount(BankAccount.fromJson(json));
          } on Object catch (_) {}
          try {
            return PaymentCard(Card.fromJson(json));
          } on Object catch (_) {}
          throw JsonDecodingException(r'Invalid JSON for Payment');
        }
''';

      expect(
        collapseWhitespace(generatedCode),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test('fromSimple tries each distinct member once', () {
      const expectedMethod = '''
        factory Payment.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
          try {
            return PaymentBankAccount(
              BankAccount.fromSimple(value, explode: explode, isHeader: isHeader),
            );
          } on DecodingException catch (_) {
          } on FormatException catch (_) {}
          try {
            return PaymentCard(
              Card.fromSimple(value, explode: explode, isHeader: isHeader),
            );
          } on DecodingException catch (_) {
          } on FormatException catch (_) {}
          throw SimpleDecodingException(r'Invalid simple value for Payment');
        }
''';

      expect(
        collapseWhitespace(generatedCode),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test('fromForm tries each distinct member once', () {
      const expectedMethod = '''
        factory Payment.fromForm(String? value, {required bool explode}) {
          try {
            return PaymentBankAccount(BankAccount.fromForm(value, explode: explode));
          } on DecodingException catch (_) {
          } on FormatException catch (_) {}
          try {
            return PaymentCard(Card.fromForm(value, explode: explode));
          } on DecodingException catch (_) {
          } on FormatException catch (_) {}
          throw SimpleDecodingException(r'Invalid form value for Payment');
        }
''';

      expect(
        collapseWhitespace(generatedCode),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test('currentEncodingShape has one case per distinct member', () {
      const expectedMethod = '''
        EncodingShape get currentEncodingShape {
          return switch (this) {
            PaymentCard(:final value) => value.currentEncodingShape,
            PaymentBankAccount(:final value) => value.currentEncodingShape,
          };
        }
''';

      expect(
        collapseWhitespace(generatedCode),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test('toParameterValue has one case per distinct member', () {
      const expectedMethod = '''
        ParameterValue? toParameterValue({bool allowEmpty = true}) => switch (this) {
          PaymentCard(:final value) => ObjectParameterValue(
            value.parameterProperties(allowEmpty: allowEmpty),
          ),
          PaymentBankAccount(:final value) => ObjectParameterValue(
            value.parameterProperties(allowEmpty: allowEmpty),
          ),
        };
''';

      expect(
        collapseWhitespace(generatedCode),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test('toJson has one case per distinct member', () {
      const expectedMethod = r'''
        Object? toJson() {
          final (dynamic _$json, String? _$discriminator) = switch (this) {
            PaymentCard(:final value) => (value.toJson(), null),
            PaymentBankAccount(:final value) => (value.toJson(), null),
          };
          return _$json;
        }
''';

      expect(
        collapseWhitespace(generatedCode),
        contains(collapseWhitespace(expectedMethod)),
      );
    });
  });

  group('when a member is repeated with the same discriminator value', () {
    late String generatedCode;

    setUp(() {
      generatedCode = emit(
        generatePayment([
          (discriminatorValue: 'card', model: card),
          (discriminatorValue: 'bank', model: bankAccount),
          (discriminatorValue: 'card', model: card),
        ], discriminator: 'kind'),
      );
    });

    test('fromJson selects the repeated member by its value', () {
      const expectedMethod = r'''
        factory Payment.fromJson(Object? json) {
          final _$discriminator = json is Map<String, Object?> ? json[r'kind'] : null;
          final _$result = switch (_$discriminator) {
            r'card' => PaymentCard(Card.fromJson(json)),
            r'bank' => PaymentBankAccount(BankAccount.fromJson(json)),
            _ => null,
          };
          if (_$result != null) {
            return _$result;
          }
          try {
            return PaymentBankAccount(BankAccount.fromJson(json));
          } on Object catch (_) {}
          try {
            return PaymentCard(Card.fromJson(json));
          } on Object catch (_) {}
          throw JsonDecodingException(r'Invalid JSON for Payment');
        }
''';

      expect(
        collapseWhitespace(generatedCode),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test('fromSimple selects the repeated member by its value', () {
      const expectedMethod = r'''
        factory Payment.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
          if (explode && value != null && value.isNotEmpty) {
            String? _$discriminator;
            if (isHeader) {
              _$discriminator = value.findHeaderDiscriminator(r'kind', {
                r'card',
                r'bank',
              });
            } else {
              final _$pairs = value.split(',');
              for (final pair in _$pairs) {
                final _$separator = pair.indexOf('=');
                if (_$separator >= 0) {
                  final _$key = pair.substring(0, _$separator);
                  if (_$key == r'kind') {
                    _$discriminator = pair.substring(_$separator + 1);
                    break;
                  }
                }
              }
            }
            if (_$discriminator == r'card') {
              return PaymentCard(
                Card.fromSimple(value, explode: explode, isHeader: isHeader),
              );
            }
            if (_$discriminator == r'bank') {
              return PaymentBankAccount(
                BankAccount.fromSimple(value, explode: explode, isHeader: isHeader),
              );
            }
          }
          try {
            return PaymentBankAccount(
              BankAccount.fromSimple(value, explode: explode, isHeader: isHeader),
            );
          } on DecodingException catch (_) {
          } on FormatException catch (_) {}
          try {
            return PaymentCard(
              Card.fromSimple(value, explode: explode, isHeader: isHeader),
            );
          } on DecodingException catch (_) {
          } on FormatException catch (_) {}
          throw SimpleDecodingException(r'Invalid simple value for Payment');
        }
''';

      expect(
        collapseWhitespace(generatedCode),
        contains(collapseWhitespace(expectedMethod)),
      );
    });
  });

  group('when a member is listed with two discriminator values', () {
    late List<Class> classes;
    late String generatedCode;

    setUp(() {
      classes = generatePayment([
        (discriminatorValue: 'credit', model: card),
        (discriminatorValue: 'debit', model: card),
      ], discriminator: 'kind');
      generatedCode = emit(classes);
    });

    test('each value gets its own variant class', () {
      expect(classes.map((c) => c.name), [
        'Payment',
        'PaymentCard',
        'PaymentCardModel',
      ]);
    });

    test('toJson adds the value of the variant', () {
      const expectedMethod = r'''
        Object? toJson() {
          final (dynamic _$json, String? _$discriminator) = switch (this) {
            PaymentCard(:final value) => (value.toJson(), r'credit'),
            PaymentCardModel(:final value) => (value.toJson(), r'debit'),
          };
          if (_$discriminator != null && _$json is Map<String, Object?>) {
            final _$map = <String, Object?>{..._$json};
            _$map.putIfAbsent(r'kind', () => _$discriminator);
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
}
