import 'package:multipart_3_1_api/multipart_3_1_api.dart';
import 'package:test/test.dart';
import 'package:test_helpers/test_helpers.dart';
import 'package:tonik_util/tonik_util.dart';

void main() {
  test('rejects an array whose items are nullable in one member', () async {
    final server = await RawRequestServer.start();
    final api = Multipart31Api(CustomServer(baseUrl: server.baseUrl));

    final error = requireError(
      await api.postLabelsNullableInOneMember(
        body: const LabelsNullableInOneMember(
          documentLabels: DocumentLabels(labels: ['a']),
          legacyLabels: LegacyLabels(labels: ['a']),
        ),
      ),
    );

    expect(error.type, TonikErrorType.encoding);
    expect(
      error.error,
      isA<EncodingException>().having(
        (exception) => exception.message,
        'message',
        'Multipart property "labels" has incompatible definitions '
            '(ListModel and ListModel).',
      ),
    );
    expect(server.requestCount, 0);
  });

  test('rejects a map whose values are nullable in one member', () async {
    final server = await RawRequestServer.start();
    final api = Multipart31Api(CustomServer(baseUrl: server.baseUrl));

    final error = requireError(
      await api.postTitlesNullableInOneMember(
        body: const TitlesNullableInOneMember(
          documentTitles: DocumentTitles(titles: {'en': 'Report'}),
          legacyTitles: LegacyTitles(titles: {'en': 'Report'}),
        ),
      ),
    );

    expect(error.type, TonikErrorType.encoding);
    expect(
      error.error,
      isA<EncodingException>().having(
        (exception) => exception.message,
        'message',
        'Multipart property "titles" has incompatible definitions '
            '(MapModel and MapModel).',
      ),
    );
    expect(server.requestCount, 0);
  });

  test('skips null items when both members allow them', () async {
    final server = await RawRequestServer.start();
    final api = Multipart31Api(CustomServer(baseUrl: server.baseUrl));

    final response = await api.postLabelsNullableInBothMembers(
      body: const LabelsNullableInBothMembers(
        inlineNullableLabels: InlineNullableLabels(labels: ['a', null, 'b']),
        legacyLabels: LegacyLabels(labels: ['a', null, 'b']),
      ),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['labels', 'labels']);
    expect(wire.parts.map((part) => part.bodyText), ['a', 'b']);
  });
}
