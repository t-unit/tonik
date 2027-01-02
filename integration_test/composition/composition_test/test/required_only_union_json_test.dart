import 'package:composition_api/composition_api.dart';
import 'package:test/test.dart';

void main() {
  test('anyOf sends the one property it was read with', () {
    final contact = Contact.fromJson(const {
      'name': 'Ann',
      'note': 'VIP',
      'email': 'ann@example.com',
    });
    expect(contact.toJson(), {
      'name': 'Ann',
      'note': 'VIP',
      'email': 'ann@example.com',
    });
  });

  test('anyOf sends both properties it was read with', () {
    final contact = Contact.fromJson(const {
      'name': 'Ann',
      'email': 'ann@example.com',
      'phone': '123',
    });
    expect(contact.toJson(), {
      'name': 'Ann',
      'email': 'ann@example.com',
      'phone': '123',
    });
  });

  test('the value of the object is sent when a branch has another one', () {
    const contact = Contact(
      contactModel: ContactModel(name: 'Ann', email: 'new@example.com'),
      contactAnyOfModel: ContactAnyOfModel(
        contactAnyOfEmailModel: ContactAnyOfEmailModel(
          email: 'old@example.com',
        ),
      ),
    );
    expect(contact.toJson(), {'name': 'Ann', 'email': 'new@example.com'});
  });

  test('oneOf sends the property of the first branch', () {
    final contact = ExclusiveContact.fromJson(const {
      'name': 'Ann',
      'note': 'VIP',
      'email': 'ann@example.com',
    });
    expect(contact.toJson(), {
      'name': 'Ann',
      'note': 'VIP',
      'email': 'ann@example.com',
    });
  });

  test('oneOf sends the property of the second branch', () {
    final contact = ExclusiveContact.fromJson(const {
      'name': 'Ann',
      'phone': '123',
    });
    expect(contact.toJson(), {'name': 'Ann', 'phone': '123'});
  });

  test('a branch with several names sends all of them', () {
    final item = ProjectItem.fromJson(const {
      'type': 'Issue',
      'owner': 'octo',
      'repo': 'tonik',
      'number': 7,
    });
    expect(item.toJson(), {
      'type': 'Issue',
      'owner': 'octo',
      'repo': 'tonik',
      'number': 7,
    });
  });

  test('an incomplete branch keeps its values', () {
    final item = ProjectItem.fromJson(const {
      'type': 'Issue',
      'id': 1,
      'owner': 'octo',
    });
    expect(item.toJson(), {'type': 'Issue', 'id': 1, 'owner': 'octo'});
  });

  test('anyOf sends a property that is only named in required', () {
    final settings = PageSettings.fromJson(const {'public': true});
    expect(settings.toJson(), {'public': true});
  });

  test('oneOf sends an explicit null', () {
    final settings = ExclusivePageSettings.fromJson(const {'domain': null});
    expect(settings.toJson(), {'domain': null});
  });

  test('oneOf sends a nullable property that only the branch has', () {
    const settings = ExclusivePageSettings(
      exclusivePageSettingsPropertiesModel:
          ExclusivePageSettingsPropertiesModel(),
      exclusivePageSettingsOneOfModel: ExclusivePageSettingsOneOfModelDomain(
        ExclusivePageSettingsOneOfDomainModel(domain: 'example.com'),
      ),
    );
    expect(settings.toJson(), {'domain': 'example.com'});
  });

  test('oneOf leaves out the nullable property of another branch', () {
    const settings = ExclusivePageSettings(
      exclusivePageSettingsPropertiesModel:
          ExclusivePageSettingsPropertiesModel(),
      exclusivePageSettingsOneOfModel: ExclusivePageSettingsOneOfModelBuildType(
        ExclusivePageSettingsOneOfBuildTypeModel(buildType: 'workflow'),
      ),
    );
    expect(settings.toJson(), {'buildType': 'workflow'});
  });

  test('allOf sends a nullable property that only the branch has', () {
    const link = Link(
      linkModel: LinkModel(label: 'Home'),
      linkAnyOfModel: LinkAnyOfModel(
        linkAnyOfTargetModel: LinkAnyOfTargetModel(target: 'example.com'),
      ),
    );
    expect(link.toJson(), {'label': 'Home', 'target': 'example.com'});
  });

  test('a shared allOf member does not replace the value of a branch', () {
    const image = Image(
      imageOptions: ImageOptions(alt: 'Logo'),
      imageAnyOfModel: ImageAnyOfModel(
        imageAnyOfSourceModel: ImageAnyOfSourceModel(source: 'logo.png'),
      ),
    );
    expect(image.toJson(), {'alt': 'Logo', 'source': 'logo.png'});
  });

  test('a union in allOf sends the properties of the other member', () {
    final route = Route.fromJson(const {'label': 'office', 'priority': 3});
    expect(route.toJson(), {'label': 'office', 'priority': 3});
  });

  test('overlapping branches send the shared property once', () {
    final delivery = Delivery.fromJson(const {
      'parcel': 'A1',
      'email': 'ann@example.com',
      'phone': '123',
    });
    expect(delivery.toJson(), {
      'parcel': 'A1',
      'email': 'ann@example.com',
      'phone': '123',
    });
  });

  test('the smaller of two overlapping branches is sent', () {
    final delivery = Delivery.fromJson(const {
      'parcel': 'A1',
      'email': 'ann@example.com',
    });
    expect(delivery.toJson(), {'parcel': 'A1', 'email': 'ann@example.com'});
  });

  test('a branch next to a normal branch sends its properties', () {
    final issue = IssueReference.fromJson(const {
      'title': 'Crash',
      'owner': 'octo',
      'repo': 'tonik',
    });
    expect(issue.toJson(), {
      'title': 'Crash',
      'owner': 'octo',
      'repo': 'tonik',
    });
  });

  test('a property that the object and a branch require is sent once', () {
    final membership = Membership.fromJson(const {
      'name': 'Ann',
      'email': 'ann@example.com',
    });
    expect(membership.toJson(), {'name': 'Ann', 'email': 'ann@example.com'});
  });

  test('additional properties are sent next to the property of a branch', () {
    final contact = ScoredContact.fromJson(const {
      'name': 'Ann',
      'email': 'ann@example.com',
      'score': 5,
    });
    expect(contact.toJson(), {
      'name': 'Ann',
      'email': 'ann@example.com',
      'score': 5,
    });
  });

  test('pattern properties are sent next to the property of a branch', () {
    final contact = HeaderContact.fromJson(const {
      'name': 'Ann',
      'x-phone': '123',
      'x-score': 5,
    });
    expect(contact.toJson(), {'name': 'Ann', 'x-phone': '123', 'x-score': 5});
  });
}
