import 'dart:convert';

import 'package:multipart_api/multipart_api.dart';
import 'package:test/test.dart';
import 'package:test_helpers/test_helpers.dart';
import 'package:tonik_util/tonik_util.dart';

void main() {
  test('sends the nested fields of a nullable member', () async {
    final server = await RawRequestServer.start();
    final api = MultipartApi(
      CustomServer(baseUrl: server.baseUrl, serverConfig: testServerConfig()),
    );

    final response = await api.postNullableNestedMember(
      body: const NullableNestedMemberUpload(
        nullableDocumentDetails: $RawNullableDocumentDetails(
          documentTitle: DocumentTitle(title: 'Report'),
          documentOwner: DocumentOwner(owner: 'Ada'),
        ),
        documentNote: DocumentNote(note: 'Draft'),
      ),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['title', 'owner', 'note']);
    expect(wire.single('title').bodyText, 'Report');
    expect(wire.single('owner').bodyText, 'Ada');
    expect(wire.single('note').bodyText, 'Draft');
  });

  test('leaves out the nested fields of a null member', () async {
    final server = await RawRequestServer.start();
    final api = MultipartApi(
      CustomServer(baseUrl: server.baseUrl, serverConfig: testServerConfig()),
    );

    final response = await api.postNullableNestedMember(
      body: const NullableNestedMemberUpload(
        nullableDocumentDetails: null,
        documentNote: DocumentNote(note: 'Draft'),
      ),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['note']);
    expect(wire.single('note').bodyText, 'Draft');
  });

  test('sends the nested fields of a nullable body', () async {
    final server = await RawRequestServer.start();
    final api = MultipartApi(
      CustomServer(baseUrl: server.baseUrl, serverConfig: testServerConfig()),
    );

    final response = await api.postNullableComposite(
      body: const $RawNullableCompositeUpload(
        documentDetails: DocumentDetails(
          documentTitle: DocumentTitle(title: 'Report'),
          documentOwner: DocumentOwner(owner: 'Ada'),
        ),
        documentNote: DocumentNote(note: 'Draft'),
      ),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['title', 'owner', 'note']);
    expect(wire.single('title').bodyText, 'Report');
    expect(wire.single('owner').bodyText, 'Ada');
    expect(wire.single('note').bodyText, 'Draft');
  });

  test('rejects a null body before sending', () async {
    final server = await RawRequestServer.start();
    final api = MultipartApi(
      CustomServer(baseUrl: server.baseUrl, serverConfig: testServerConfig()),
    );

    final error = requireError(await api.postNullableComposite(body: null));

    expect(error.type, TonikErrorType.encoding);
    expect(
      (error.error as EncodingException).message,
      'Multipart request body must contain at least one part.',
    );
    expect(server.requestCount, 0);
  });

  test('merges the required fields of a nullable member', () async {
    final server = await RawRequestServer.start();
    final api = MultipartApi(
      CustomServer(baseUrl: server.baseUrl, serverConfig: testServerConfig()),
    );

    final response = await api.postMergedNullableMember(
      body: const MergedNullableMemberUpload(
        nullableDocumentSource: $RawNullableDocumentSource(
          info: DocumentTitle(title: 'Report'),
          tags: ['first', 'second'],
        ),
        documentSource: DocumentSource(
          info: DocumentOwner(owner: 'Ada'),
          tags: ['first', 'second'],
        ),
      ),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts, hasLength(3));
    expect(jsonDecode(wire.single('info').bodyText), {
      'title': 'Report',
      'owner': 'Ada',
    });
    expect(wire.named('tags').map((part) => part.bodyText), [
      'first',
      'second',
    ]);
  });

  test('merges only the set member when the nullable one is null', () async {
    final server = await RawRequestServer.start();
    final api = MultipartApi(
      CustomServer(baseUrl: server.baseUrl, serverConfig: testServerConfig()),
    );

    final response = await api.postMergedNullableMember(
      body: const MergedNullableMemberUpload(
        nullableDocumentSource: null,
        documentSource: DocumentSource(
          info: DocumentOwner(owner: 'Ada'),
          tags: ['first', 'second'],
        ),
      ),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts, hasLength(3));
    expect(jsonDecode(wire.single('info').bodyText), {'owner': 'Ada'});
    expect(wire.named('tags').map((part) => part.bodyText), [
      'first',
      'second',
    ]);
  });
}
