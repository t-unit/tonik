import 'package:naming_api/naming_api.dart';
import 'package:test/test.dart';

void main() {
  test('deeply nested inline objects decode and encode', () {
    const json = {
      'clusterTemplate': {
        'spec': {
          'releaseTemplate': {
            'spec': {
              'jobTemplate': {
                'spec': {
                  'podTemplate': {
                    'spec': {
                      'affinity': {
                        'podAntiAffinity': {
                          'preferredDuringSchedulingIgnoredDuringExecution': [
                            {
                              'podAffinityTerm': {
                                'namespaceSelector': {
                                  'matchExpressions': [
                                    {'key': 'team'},
                                  ],
                                  'matchExpressionGroups': [
                                    {'operator': 'Exists'},
                                  ],
                                },
                              },
                            },
                          ],
                        },
                      },
                    },
                  },
                },
              },
            },
          },
        },
      },
    };

    final workload = ScheduledWorkload.fromJson(json);

    final selector = workload
        .clusterTemplate!
        .spec!
        .releaseTemplate!
        .spec!
        .jobTemplate!
        .spec!
        .podTemplate!
        .spec!
        .affinity!
        .podAntiAffinity!
        .preferredDuringSchedulingIgnoredDuringExecution!
        .single
        .podAffinityTerm!
        .namespaceSelector!;
    expect(selector.matchExpressions!.single.key, 'team');
    expect(selector.matchExpressionGroups!.single.$operator, 'Exists');
    expect(workload.toJson(), json);
  });
}
