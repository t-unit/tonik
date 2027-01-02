import 'package:cloudflare_api/cloudflare_api.dart';
import 'package:test/test.dart';

void main() {
  test('update app sends several changed properties', () {
    final request = MagicAppUpdateRequest.fromJson(const {
      'name': 'Mail',
      'hostnames': ['mail.example.com'],
    });
    expect(request.toJson(), {
      'name': 'Mail',
      'hostnames': ['mail.example.com'],
    });
  });

  test('add app sends its required properties and its hostnames', () {
    final request = MagicAppAddSingleRequest.fromJson(const {
      'name': 'Mail',
      'type': 'Email',
      'hostnames': ['mail.example.com'],
    });
    expect(request.toJson(), {
      'name': 'Mail',
      'type': 'Email',
      'hostnames': ['mail.example.com'],
    });
  });

  test('create build sends a branch', () {
    final request = BuildsCreateBuildRequest.fromJson(const {'branch': 'main'});
    expect(request.toJson(), {'branch': 'main'});
  });

  test('add app config sends the priority declared in another member', () {
    final request = MagicAppConfigAddSingleRequest.fromJson(const {
      'account_app_id': 'ac60d3d0435248289d446cedd870bcf4',
      'priority': 1,
    });
    expect(request.toJson(), {
      'account_app_id': 'ac60d3d0435248289d446cedd870bcf4',
      'priority': 1,
    });
  });
}
