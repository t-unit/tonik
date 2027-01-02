import 'package:composition_api/composition_api.dart';
import 'package:test/test.dart';

void main() {
  test('oneOf decodes the schema name of a mapped member', () {
    final pet = PartlyMappedPet.fromJson(const {
      'petType': 'MappedDog',
      'breed': 'Collie',
    });

    expect(pet, isA<PartlyMappedPetMappedDog>());
    expect(pet.toJson(), {'petType': 'MappedDog', 'breed': 'Collie'});
  });

  test('oneOf decodes the mapping key of the same member', () {
    final pet = PartlyMappedPet.fromJson(const {
      'petType': 'dog',
      'breed': 'Collie',
    });

    expect(pet, isA<PartlyMappedPetMappedDog>());
    expect(pet.toJson(), {'petType': 'dog', 'breed': 'Collie'});
  });

  test('oneOf decodes the schema name of an unmapped member', () {
    final pet = PartlyMappedPet.fromJson(const {'petType': 'UnmappedCat'});

    expect(pet, isA<PartlyMappedPetUnmappedCat>());
    expect(pet.toJson(), {'petType': 'UnmappedCat'});
  });

  test('oneOf decodes the schema name from simple encoding', () {
    final pet = PartlyMappedPet.fromSimple(
      'petType=MappedDog,breed=Collie',
      explode: true,
    );

    expect(pet, isA<PartlyMappedPetMappedDog>());
    expect(pet.toJson(), {'petType': 'MappedDog', 'breed': 'Collie'});
  });

  test('oneOf decodes the schema name from a header', () {
    final pet = PartlyMappedPet.fromSimple(
      'petType=MappedDog,breed=Collie',
      explode: true,
      isHeader: true,
    );

    expect(pet, isA<PartlyMappedPetMappedDog>());
    expect(pet.toJson(), {'petType': 'MappedDog', 'breed': 'Collie'});
  });

  test('oneOf decodes the schema name from form encoding', () {
    final pet = PartlyMappedPet.fromForm(
      'petType=MappedDog&breed=Collie',
      explode: true,
    );

    expect(pet, isA<PartlyMappedPetMappedDog>());
    expect(pet.toJson(), {'petType': 'MappedDog', 'breed': 'Collie'});
  });

  test('mapping key wins over the schema name it equals', () {
    final pet = SwappedNamePet.fromJson(const {'petType': 'MappedDog'});

    expect(pet, isA<SwappedNamePetUnmappedCat>());
    expect(pet.toJson(), {'petType': 'MappedDog'});
  });

  test('member mapped from another schema name keeps its own name', () {
    final pet = SwappedNamePet.fromJson(const {'petType': 'UnmappedCat'});

    expect(pet, isA<SwappedNamePetUnmappedCat>());
    expect(pet.toJson(), {'petType': 'UnmappedCat'});
  });
}
