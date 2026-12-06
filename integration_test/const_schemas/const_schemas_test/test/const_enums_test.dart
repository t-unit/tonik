import 'package:const_schemas_api/const_schemas_api.dart';
import 'package:test/test.dart';
import 'package:test_helpers/test_helpers.dart';

void main() {
  late ConstsApi api;

  setUpAll(() async {
    final imposterServer = await setupImposterServer();
    api = ConstsApi(
      CustomServer(
        baseUrl: 'http://localhost:${imposterServer.port}/v1',
        serverConfig: testServerConfig(),
      ),
    );
  });

  group('const string properties', () {
    test('decode into single-value enums', () async {
      final widget = requireSuccess(await api.getWidget(variant: 'valid'))
          .value;

      expect(widget.kind, WidgetKindModel.widget);
      expect(widget.version, WidgetVersionModel.v1);
      expect(widget.toJson(), {'kind': 'widget', 'version': 'v1'});
    });

    test('absent const property with matching default decodes to the '
        'default', () async {
      final widget = requireSuccess(await api.getWidget(variant: 'defaulted'))
          .value;

      expect(Widget.versionDefault, WidgetVersionModel.v1);
      expect(widget.version, WidgetVersionModel.v1);
    });
  });

  test('typeless const properties of oneOf members decode into '
      'single-value enums', () async {
    final shape = requireSuccess(await api.getShape(variant: 'square')).value;
    final pet = requireSuccess(await api.getPet(variant: 'dog')).value;

    expect((shape as ShapeSquare).value.kind, SquareKindModel.square);
    expect((pet as PetDog).value.petType, DogPetTypeModel.dog);
  });

  group('oneOf of a const literal and an integer', () {
    test('decodes the const literal', () async {
      final size = requireSuccess(await api.getSize(variant: 'auto')).value;

      expect(size.toJson(), 'auto');
    });

    test('decodes an integer into the integer member', () async {
      final size = requireSuccess(await api.getSize(variant: 'five')).value;

      expect(size, isA<SizeSettingInt>());
      expect((size as SizeSettingInt).value, 5);
    });
  });
}
