import 'dart:convert';

import 'package:adversarial_strings_api/adversarial_strings_api.dart';
import 'package:big_decimal/big_decimal.dart';
import 'package:test/test.dart';
import 'package:test_helpers/test_helpers.dart';

void main() {
  late ImposterServer imposterServer;
  late String baseUrl;

  setUpAll(() async {
    imposterServer = await setupImposterServer();
    baseUrl = 'http://localhost:${imposterServer.port}/v1';
  });

  group('static server URL with single quote', () {
    test('baseUrl preserves the single quote', () {
      final server = ApiOreillyServer();
      expect(server.baseUrl, "https://api.o'reilly.example.com/v1");
    });
  });

  group('templated server URL with single quote', () {
    test('baseUrl preserves the single quote with default variable', () {
      final server = ItsABenv7DServer();
      expect(server.baseUrl, "https://it's-a-prod.example.com/v1");
    });

    test('baseUrl preserves the single quote with custom variable', () {
      final server = ItsABenv7DServer(env: 'staging');
      expect(server.baseUrl, "https://it's-a-staging.example.com/v1");
    });
  });

  group('oneOf with quoted discriminator values', () {
    test('toJson includes quoted discriminator value', () {
      const result = QuotedOneOfSuccessResult(SuccessResult(value: 'ok'));
      final json = result.toJson()! as Map<String, Object?>;
      expect(json['type'], "it's-success");
      expect(json['value'], 'ok');
    });

    test('fromJson dispatches on quoted discriminator value', () {
      final json = <String, Object?>{'type': "it's-success", 'value': 'ok'};
      final result = QuotedOneOf.fromJson(json);
      expect(result, isA<QuotedOneOfSuccessResult>());
      final success = (result as QuotedOneOfSuccessResult).value;
      expect(success.value, 'ok');
    });

    test('json round-trip preserves quoted discriminator', () {
      const original = QuotedOneOfErrorResult(ErrorResult(message: 'fail'));
      final json = original.toJson();
      final reconstructed = QuotedOneOf.fromJson(json);
      expect(reconstructed, isA<QuotedOneOfErrorResult>());
      final error = (reconstructed as QuotedOneOfErrorResult).value;
      expect(error.message, 'fail');
    });
  });

  group('anyOf with quoted discriminator values', () {
    test('toJson includes quoted discriminator value in map', () {
      const model = QuotedAnyOf(personModel: PersonModel(name: 'Alice'));
      final json = model.toJson()! as Map<String, Object?>;
      expect(json['kind'], "it's-person");
      expect(json['name'], 'Alice');
    });

    test(
      'toJson includes different quoted discriminator for other variant',
      () {
        const model = QuotedAnyOf(companyModel: CompanyModel(title: 'Acme'));
        final json = model.toJson()! as Map<String, Object?>;
        expect(json['kind'], "it's-company");
        expect(json['title'], 'Acme');
      },
    );
  });

  group('anyOf with quoted discriminator field name', () {
    test('toJson uses quoted field name as map key', () {
      const model = QuotedDiscriminatorField(
        personModel: PersonModel(name: 'Bob'),
      );
      final json = model.toJson()! as Map<String, Object?>;
      expect(json["it's-type"], 'person');
      expect(json['name'], 'Bob');
    });

    test('toJson uses quoted field name for other variant', () {
      const model = QuotedDiscriminatorField(
        companyModel: CompanyModel(title: 'Corp'),
      );
      final json = model.toJson()! as Map<String, Object?>;
      expect(json["it's-type"], 'company');
      expect(json['title'], 'Corp');
    });
  });

  group('oneOf with both single and double quotes in discriminator', () {
    test('toJson includes discriminator with both quote types', () {
      const result = BothQuotesOneOfSuccessResult(SuccessResult(value: 'ok'));
      final json = result.toJson()! as Map<String, Object?>;
      expect(json['type'], 'it\'s a "success"');
    });

    test('fromJson dispatches on discriminator with both quote types', () {
      final json = <String, Object?>{
        'type': 'it\'s a "success"',
        'value': 'ok',
      };
      final result = BothQuotesOneOf.fromJson(json);
      expect(result, isA<BothQuotesOneOfSuccessResult>());
    });

    test('json round-trip with both quote types', () {
      const original = BothQuotesOneOfErrorResult(ErrorResult(message: 'fail'));
      final json = original.toJson();
      final reconstructed = BothQuotesOneOf.fromJson(json);
      expect(reconstructed, isA<BothQuotesOneOfErrorResult>());
    });
  });

  group('oneOf with triple-double-quotes in discriminator', () {
    test('toJson includes discriminator with triple quotes', () {
      const result = TripleQuoteOneOfSuccessResult(SuccessResult(value: 'ok'));
      final json = result.toJson()! as Map<String, Object?>;
      expect(json['type'], 'it\'s a """success"""');
    });

    test('fromJson dispatches on discriminator with triple quotes', () {
      final json = <String, Object?>{
        'type': 'it\'s a """success"""',
        'value': 'ok',
      };
      final result = TripleQuoteOneOf.fromJson(json);
      expect(result, isA<TripleQuoteOneOfSuccessResult>());
    });
  });

  group('object with double-quote in property name', () {
    test('toJson uses double-quoted property key', () {
      const obj = ObjectWithDoubleQuoteProp(id: 'x', fieldname: 'val');
      final json = obj.toJson()! as Map<String, Object?>;
      expect(json['id'], 'x');
      expect(json['field"name'], 'val');
    });

    test('fromJson reads double-quoted property key', () {
      final json = <String, Object?>{'id': 'x', 'field"name': 'val'};
      final obj = ObjectWithDoubleQuoteProp.fromJson(json);
      expect(obj.id, 'x');
      expect(obj.fieldname, 'val');
    });

    test('json round-trip with double-quoted property key', () {
      const original = ObjectWithDoubleQuoteProp(id: 'rt', fieldname: 'test');
      final json = original.toJson();
      final reconstructed = ObjectWithDoubleQuoteProp.fromJson(json);
      expect(reconstructed.id, 'rt');
      expect(reconstructed.fieldname, 'test');
    });
  });

  group('oneOf with dollar sign in discriminator values', () {
    test('toJson includes dollar-sign discriminator value', () {
      const result = DollarOneOfSuccessResult(SuccessResult(value: 'ok'));
      final json = result.toJson()! as Map<String, Object?>;
      expect(json['type'], r'$success');
      expect(json['value'], 'ok');
    });

    test('fromJson dispatches on dollar-sign discriminator value', () {
      final json = <String, Object?>{'type': r'$success', 'value': 'ok'};
      final result = DollarOneOf.fromJson(json);
      expect(result, isA<DollarOneOfSuccessResult>());
    });

    test('json round-trip with dollar-sign discriminator', () {
      const original = DollarOneOfErrorResult(ErrorResult(message: 'fail'));
      final json = original.toJson();
      final reconstructed = DollarOneOf.fromJson(json);
      expect(reconstructed, isA<DollarOneOfErrorResult>());
      final error = (reconstructed as DollarOneOfErrorResult).value;
      expect(error.message, 'fail');
    });
  });

  group('object with backslash in property name', () {
    test('toJson uses backslash property key', () {
      const obj = ObjectWithBackslashProp(
        id: 'x',
        pathBackslashBackslashTo: 'val',
      );
      final json = obj.toJson()! as Map<String, Object?>;
      expect(json['id'], 'x');
      expect(json[r'path\\to'], 'val');
    });

    test('fromJson reads backslash property key', () {
      final json = <String, Object?>{'id': 'x', r'path\\to': 'val'};
      final obj = ObjectWithBackslashProp.fromJson(json);
      expect(obj.id, 'x');
      expect(obj.pathBackslashBackslashTo, 'val');
    });

    test('json round-trip with backslash property key', () {
      const original = ObjectWithBackslashProp(
        id: 'rt',
        pathBackslashBackslashTo: 'test',
      );
      final json = original.toJson();
      final reconstructed = ObjectWithBackslashProp.fromJson(json);
      expect(reconstructed.id, 'rt');
      expect(reconstructed.pathBackslashBackslashTo, 'test');
    });
  });

  group('multipart URL-encoded complex-object with quoted property name', () {
    test('constructs request body data class without throwing', () {
      const body = UploadUrlencodedQuotedPropPostBodyBodyModel(
        itsForm: UploadUrlencodedQuotedPropPostBodyBodyItsFormModel(
          firstName: 'Ada',
          lastName: 'Lovelace',
        ),
      );

      expect(body.itsForm.firstName, 'Ada');
      expect(body.itsForm.lastName, 'Lovelace');
    });

    test('toJson preserves the quoted property key on the outer body', () {
      const body = UploadUrlencodedQuotedPropPostBodyBodyModel(
        itsForm: UploadUrlencodedQuotedPropPostBodyBodyItsFormModel(
          firstName: 'Ada',
          lastName: 'Lovelace',
        ),
      );

      final json = body.toJson()! as Map<String, Object?>;
      expect(json.containsKey("it's-form"), isTrue);
    });
  });

  group('multipart URL-encoded free-form map with quoted property name', () {
    test('constructs request body data class without throwing', () {
      const body = UploadUrlencodedQuotedMapPostBodyBodyModel(
        itsMeta: {'a': '1', 'b': '2'},
      );

      expect(body.itsMeta['a'], '1');
      expect(body.itsMeta['b'], '2');
    });

    test('toJson preserves the quoted property key on the outer body', () {
      const body = UploadUrlencodedQuotedMapPostBodyBodyModel(
        itsMeta: {'a': '1'},
      );

      final json = body.toJson()! as Map<String, Object?>;
      expect(json.containsKey("it's-meta"), isTrue);
    });
  });

  group('quoted media alternatives', () {
    test(
      'preserves quoted media type and selects its response subclass',
      () async {
        final result = await _api(baseUrl).echoQuotedMedia(
          body: const QuotedMediaBodyItsJson(BasicObject(name: 'quoted')),
        );

        expect(result, isTonikSuccess);
        final success = requireSuccess(result);
        expect(success.value, isA<QuotedMediaResponseItsJson>());
        expect(
          (success.value as QuotedMediaResponseItsJson).body.name,
          'quoted',
        );

        final recordedRequest = await imposterServer.takeRequest();
        expect(
          recordedRequest.headers['content-type'],
          "application/it's+json",
        );
        expect(jsonDecode(recordedRequest.body!), {'name': 'quoted'});
      },
    );

    test('keeps the colliding unquoted media alternative usable', () async {
      final result = await _api(baseUrl).echoQuotedMedia(
        body: const QuotedMediaBodyItsJsonModel(BasicObject(name: 'plain')),
      );

      expect(result, isTonikSuccess);
      final success = requireSuccess(result);
      expect(success.value, isA<QuotedMediaResponseItsJson2>());
      expect((success.value as QuotedMediaResponseItsJson2).body.name, 'plain');

      final recordedRequest = await imposterServer.takeRequest();
      expect(recordedRequest.headers['content-type'], 'application/its+json');
      expect(jsonDecode(recordedRequest.body!), {'name': 'plain'});
    });
  });

  test('operation with examples beyond the double range works', () async {
    final result = await _api(baseUrl).echoLimits(
      maximum: 99.5,
      body: const Limits(maxAmount: 12.5, history: [1.5, 2.5]),
    );

    expect(result, isTonikSuccess);
    final success = requireSuccess(result);
    expect(success.value, const Limits(maxAmount: 12.5, history: [1.5, 2.5]));

    final recordedRequest = await imposterServer.takeRequest();
    expect(recordedRequest.headers['x-maximum'], '99.5');
    expect(jsonDecode(recordedRequest.body!), {
      'maxAmount': 12.5,
      'history': [1.5, 2.5],
    });
  });

  group('root JSON string request bodies', () {
    test('alias body is sent as a quoted JSON string', () async {
      await _api(baseUrl).sendRootAlias(body: 'alias-body');

      final recordedRequest = await imposterServer.takeRequest();
      expect(recordedRequest.body, '"alias-body"');
      expect(jsonDecode(recordedRequest.body!), 'alias-body');
    });

    test('oneOf string variant is sent as a quoted JSON string', () async {
      await _api(baseUrl)
          .sendRootOneOf(body: const RootStringOneOfString('one-of-body'));

      final recordedRequest = await imposterServer.takeRequest();
      expect(recordedRequest.body, '"one-of-body"');
      expect(jsonDecode(recordedRequest.body!), 'one-of-body');
    });

    test('oneOf integer variant is sent as a JSON number', () async {
      await _api(baseUrl).sendRootOneOf(body: const RootStringOneOfInt(7));

      final recordedRequest = await imposterServer.takeRequest();
      expect(recordedRequest.body, '7');
      expect(jsonDecode(recordedRequest.body!), 7);
    });

    test('oneOf bool variant is sent as a JSON boolean', () async {
      await _api(baseUrl).sendRootOneOf(body: const RootStringOneOfBool(true));

      final recordedRequest = await imposterServer.takeRequest();
      expect(recordedRequest.body, 'true');
      expect(jsonDecode(recordedRequest.body!), isTrue);
    });

    test('anyOf string variant is sent as a quoted JSON string', () async {
      await _api(baseUrl)
          .sendRootAnyOf(body: const RootStringAnyOf(string: 'any-of-body'));

      final recordedRequest = await imposterServer.takeRequest();
      expect(recordedRequest.body, '"any-of-body"');
      expect(jsonDecode(recordedRequest.body!), 'any-of-body');
    });

    test('anyOf bool variant is sent as a JSON boolean', () async {
      await _api(baseUrl)
          .sendRootAnyOf(body: const RootStringAnyOf(bool: true));

      final recordedRequest = await imposterServer.takeRequest();
      expect(recordedRequest.body, 'true');
      expect(jsonDecode(recordedRequest.body!), isTrue);
    });

    test('oneOf decimal variant is sent as a quoted JSON string', () async {
      await _api(baseUrl).sendRootDecimalOneOf(
        body: RootDecimalOneOfDecimal(BigDecimal.parse('12.34')),
      );

      final recordedRequest = await imposterServer.takeRequest();
      expect(recordedRequest.body, '"12.34"');
      expect(jsonDecode(recordedRequest.body!), '12.34');
    });
  });

  group('object with quoted property name', () {
    test('toJson uses quoted property key', () {
      const obj = ObjectWithQuotedProp(id: 'x');
      final json = obj.toJson()! as Map<String, Object?>;
      expect(json['id'], 'x');
    });

    test('fromJson reads quoted property key', () {
      final json = <String, Object?>{'id': 'test-id'};
      final obj = ObjectWithQuotedProp.fromJson(json);
      expect(obj.id, 'test-id');
    });

    test('json round-trip preserves id through quoted schema', () {
      const original = ObjectWithQuotedProp(id: 'round-trip');
      final json = original.toJson();
      final reconstructed = ObjectWithQuotedProp.fromJson(json);
      expect(reconstructed.id, 'round-trip');
    });
  });
}

AdversarialApi _api(String baseUrl) => AdversarialApi(
  CustomServer(baseUrl: baseUrl, serverConfig: testServerConfig()),
);
