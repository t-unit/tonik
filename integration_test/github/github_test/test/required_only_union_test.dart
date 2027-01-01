import 'package:github_api/github_api.dart';
import 'package:test/test.dart';

void main() {
  test('create campaign sends the selected code scanning alerts', () {
    const json = {
      'name': 'Cleanup',
      'description': 'Fix old alerts',
      'ends_at': '2027-03-01T00:00:00.000Z',
      'code_scanning_alerts': [
        {
          'repository_id': 1,
          'alert_numbers': [1, 2],
        },
      ],
    };
    final body = OrgsOrgCampaignsPostBodyBodyAllOfModel.fromJson(json);
    expect(body.toJson(), containsPair('name', 'Cleanup'));
    expect(
      body.toJson(),
      containsPair('code_scanning_alerts', json['code_scanning_alerts']),
    );
    expect(body.toJson(), isNot(contains('secret_scanning_alerts')));
  });

  test('create campaign sends the selected secret scanning alerts', () {
    final body = OrgsOrgCampaignsPostBodyBodyAllOfModel.fromJson(const {
      'name': 'Cleanup',
      'description': 'Fix old alerts',
      'ends_at': '2027-03-01T00:00:00.000Z',
      'secret_scanning_alerts': [1, 2],
    });
    expect(body.toJson(), containsPair('secret_scanning_alerts', [1, 2]));
    expect(body.toJson(), isNot(contains('code_scanning_alerts')));
  });

  test('add project item sends an id next to an owner', () {
    final body =
        OrgsOrgProjectsV2ProjectNumberItemsPostBodyBodyAllOfModel.fromJson(
          const {'type': 'Issue', 'id': 1, 'owner': 'octo'},
        );
    expect(body.toJson(), {'type': 'Issue', 'id': 1, 'owner': 'octo'});
  });

  test('update pages does not send a custom domain that was not set', () {
    final body = ReposOwnerRepoPagesPutBodyBodyAnyOfModel.fromJson(const {
      'build_type': 'legacy',
    });
    expect(body.toJson(), {'build_type': 'legacy'});
  });

  test('update pages sends null to remove the custom domain', () {
    final body = ReposOwnerRepoPagesPutBodyBodyAnyOfModel.fromJson(const {
      'cname': null,
    });
    expect(body.toJson(), {'cname': null});
  });
}
