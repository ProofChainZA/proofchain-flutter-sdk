import 'package:proofchain_sdk/proofchain.dart';
import 'package:test/test.dart';

import 'support/local_api.dart';

const _tierSet = {
  'id': 'ts-1',
  'tenant_id': 't-1',
  'scope': 'global',
  'cohort_id': null,
  'mode': 'percentile',
  'name': 'Season badges',
  'tiers': [
    {
      'key': 'rookie',
      'name': 'Rookie',
      'order': 0,
      'cutoff': 0,
      'color': null,
      'metadata': null
    },
    {
      'key': 'legend',
      'name': 'Legend',
      'order': 1,
      'cutoff': 90,
      'color': '#ffd700',
      'metadata': {'i18n_key': 'badge.legend'}
    },
  ],
  'is_active': true,
  'computed_cutoffs': {'0': 0, '1': 812.5},
  'cutoffs_refreshed_at': '2026-11-30T00:00:00Z',
  'created_at': '2026-01-01T00:00:00Z',
  'updated_at': '2026-11-30T00:00:00Z',
};

void main() {
  test('listTiers sends end-user auth and include_inactive only when set',
      () async {
    final requests = <Uri>[];
    final api = await LocalApi.start((request) async {
      requests.add(request.uri);
      expect(request.method, 'GET');
      expect(request.headers.value('authorization'), 'Bearer jwt_fan');
      expect(request.headers.value('x-tenant-id'), 'tenant_slug');
      await respond(request, [_tierSet]);
    });
    final sdk = ProofChain.forEndUser(
        userToken: 'jwt_fan',
        tenantId: 'tenant_slug',
        baseUrl: api.url,
        maxRetries: 0);
    addTearDown(sdk.close);

    final sets = await sdk.fanscoreTiers.listTiers();
    await sdk.fanscoreTiers.listTiers(includeInactive: true);
    await sdk.fanscoreTiers.listTiers(includeInactive: false);

    expect(requests.map((uri) => uri.path), everyElement('/fanscore/tiers'));
    expect(requests[0].queryParameters, isEmpty);
    expect(requests[1].queryParameters, {'include_inactive': 'true'});
    expect(requests[2].queryParameters, {'include_inactive': 'false'});
    expect(sets.single.tiers.map((tier) => tier.key), ['rookie', 'legend']);
    expect(sets.single.tiers[0].metadata, isNull);
    expect(sets.single.tiers[1].metadata, {'i18n_key': 'badge.legend'});
    expect(sets.single.computed_cutoffs?['1'], 812.5);
  });

  test('getTierSet escapes the tier set id', () async {
    final api = await LocalApi.start((request) async {
      expect(request.uri.path, '/fanscore/tiers/ts%2F1');
      await respond(request, _tierSet);
    });
    final sdk = ProofChain(ProofChainOptions(
        baseUrl: api.url, apiKey: 'fixture-key', maxRetries: 0));
    addTearDown(sdk.close);

    final set = await sdk.fanscoreTiers.getTierSet('ts/1');

    expect(set.id, 'ts-1');
    expect(set.mode, 'percentile');
  });

  test('FanScoreBadgeBlocks decodes top and next badge standings', () {
    final ladder = [
      {
        'key': 'regular',
        'name': 'Regular',
        'order': 0,
        'color': null,
        'metadata': null,
        'min_score': 100,
        'max_score': 500
      },
      {
        'key': 'legend',
        'name': 'Legend',
        'order': 1,
        'color': '#ffd700',
        'metadata': {'glow': true},
        'min_score': 500,
        'max_score': null
      },
    ];
    final standing = {
      'tier_set_id': 'ts-1',
      'tier_set_name': null,
      'scope': 'cohort',
      'cohort_id': 'cohort-1',
      'cohort_name': 'Tacticians',
      'mode': 'band',
      'color': null,
      'materialized': true,
      'updated_at': null,
      'ladder': ladder,
    };
    final blocks = FanScoreBadgeBlocks.fromJson({
      'tier': {
        'top_tier': 'Legend',
        'tiers': [
          {
            ...standing,
            'key': 'legend',
            'name': 'Legend',
            'order': 1,
            'metadata': {'glow': true},
            'cutoff': 500,
            'score': 812.5,
            'next': null,
            'progress': null,
          },
          {
            ...standing,
            'key': 'regular',
            'name': 'Regular',
            'order': 0,
            'metadata': null,
            'cutoff': 100,
            'score': 300,
            'next': {
              'key': 'legend',
              'name': 'Legend',
              'order': 1,
              'color': '#ffd700',
              'metadata': {'glow': true},
              'min_score': 500,
              'points_needed': 200
            },
            'progress': 0.5,
          },
        ],
      },
      'league': {
        'leagues': [
          {
            'cohort_id': 'cohort-1',
            'cohort_name': 'Tacticians',
            'month': '2026-11-01',
            'league_order': 2,
            'league_name': null,
            'zone': 'promotion',
            'moved': 'promoted',
            'monthly_percentile': 91.5
          }
        ]
      },
    });

    final [top, climbing] = blocks.tier!.tiers;
    expect(top.key, 'legend');
    expect(top.next, isNull);
    expect(top.progress, isNull);
    expect(climbing.next?.key, 'legend');
    expect(climbing.next?.points_needed, 200);
    expect(climbing.progress, 0.5);
    expect(climbing.ladder.last.max_score, isNull);
    expect(blocks.league!.leagues.single.zone, 'promotion');
    expect(FanScoreBadgeBlocks.fromJson({}).tier, isNull);
  });

  test('getMyBadges reads /fanscore/me with the profile slug', () async {
    final requests = <Uri>[];
    final api = await LocalApi.start((request) async {
      requests.add(request.uri);
      expect(request.headers.value('authorization'), 'Bearer jwt_fan');
      await respond(request, {
        'profile': {'slug': 'app'},
        'tier': {
          'top_tier': 'Fan',
          'tiers': [
            {
              'tier_set_id': 'ts-1',
              'scope': 'global',
              'mode': 'percentile',
              'key': 'fan',
              'name': 'Fan',
              'order': 1,
              'materialized': true,
              'cutoff': 409,
              'score': 700,
              'next': {
                'key': 'superfan',
                'name': 'Superfan',
                'order': 2,
                'min_score': 995.25,
                'points_needed': 295.25
              },
              'progress': 0.5,
              'ladder': <Object?>[],
            }
          ],
        },
      });
    });
    final sdk = ProofChain.forEndUser(
        userToken: 'jwt_fan',
        tenantId: 'tenant_slug',
        baseUrl: api.url,
        maxRetries: 0);
    addTearDown(sdk.close);

    final badges = await sdk.fanscoreProfiles.getMyBadges(profile: 'app');
    final raw = await sdk.fanscoreProfiles.getMyProfile();

    expect(requests.map((uri) => uri.path), everyElement('/fanscore/me'));
    expect(requests[0].queryParameters, {'profile': 'app'});
    expect(requests[1].queryParameters, isEmpty);
    final current = badges.tier!.tiers.single;
    expect(current.key, 'fan');
    expect(current.next?.key, 'superfan');
    expect(current.next?.points_needed, 295.25);
    expect(badges.league, isNull);
    expect(raw['profile'], {'slug': 'app'});
  });
}
