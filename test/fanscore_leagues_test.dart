import 'package:proofchain_sdk/proofchain.dart';
import 'package:test/test.dart';

import 'support/local_api.dart';

const _standing = {
  'cohort_id': 'c1',
  'month': '2026-12-01',
  'is_final': false,
  'computed_at': '2026-12-07T08:00:00Z',
  'n_leagues': 10,
  'league_order': 2,
  'league_name': 'Champions',
  'league_size': 120,
  'scored_count': 80,
  'rank': 8,
  'score': 412,
  'zone': 'safe',
  'promotion_zone_size': 3,
  'relegation_zone_size': 3,
  'places_from_promotion': 5,
  'promotion_cutoff_score': 530.5,
  'places_above_relegation': 72,
  'rank_change': 2,
  'previous': {
    'month': '2026-11-01',
    'league_order': 2,
    'league_name': 'Champions',
    'rank': 10,
    'league_size': 118,
    'zone': 'safe',
    'moved': 'stayed',
    'monthly_percentile': 91.5,
    'new_league_order': 2,
  },
  'neighbours': [
    {
      'rank': 7,
      'fan_id': 'f7',
      'display_name': 'Ana',
      'country': 'DE',
      'avatar_url': null,
      'score': 420.25,
      'zone': 'safe',
      'is_me': false,
    },
    {
      'rank': 8,
      'fan_id': 'me',
      'display_name': null,
      'country': null,
      'avatar_url': null,
      'score': 412,
      'zone': 'safe',
      'is_me': true,
    },
  ],
};

void main() {
  test('getMyStanding escapes the cohort id and sends around only when set',
      () async {
    final requests = <Uri>[];
    final api = await LocalApi.start((request) async {
      requests.add(request.uri);
      expect(request.headers.value('authorization'), 'Bearer jwt_fan');
      await respond(request, _standing);
    });
    final sdk = ProofChain.forEndUser(
        userToken: 'jwt_fan',
        tenantId: 'tenant_slug',
        baseUrl: api.url,
        maxRetries: 0);
    addTearDown(sdk.close);

    final standing = await sdk.fanscoreLeagues.getMyStanding('c/1');
    await sdk.fanscoreLeagues.getMyStanding('c1', around: 0);

    expect(requests[0].path, '/fanscore/leagues/c%2F1/me/standing');
    expect(requests[0].queryParameters, isEmpty);
    expect(requests[1].path, '/fanscore/leagues/c1/me/standing');
    expect(requests[1].queryParameters, {'around': '0'});

    expect(standing.rank, 8);
    expect(standing.score, 412);
    expect(standing.places_from_promotion, 5);
    expect(standing.promotion_cutoff_score, 530.5);
    expect(standing.rank_change, 2);
    expect(standing.previous?.moved, 'stayed');
    expect(standing.previous?.rank, 10);
    expect(standing.neighbours.map((row) => row.is_me), [false, true]);
    expect(standing.neighbours.first.score, 420.25);
  });

  test('a newcomer has no previous result or rank change', () {
    final standing = LeagueStandingResponse.fromJson({
      ..._standing,
      'rank_change': null,
      'previous': null,
      'places_from_promotion': null,
    });

    expect(standing.previous, isNull);
    expect(standing.rank_change, isNull);
    expect(standing.places_from_promotion, isNull);
  });

  test(
      'provisional standing exposes the placement cutoff; settled defaults off',
      () {
    final provisional = LeagueStandingResponse.fromJson({
      ..._standing,
      'provisional': true,
      'placement_cutoff_score': 96.0,
      'places_from_promotion': null,
      'previous': null,
    });
    expect(provisional.provisional, isTrue);
    expect(provisional.placement_cutoff_score, 96.0);

    // Responses from before the field existed decode as settled.
    final settled = LeagueStandingResponse.fromJson(_standing);
    expect(settled.provisional, isFalse);
    expect(settled.placement_cutoff_score, isNull);
  });

  test('getLadder decodes leagues top first with key and metadata', () async {
    final requests = <Uri>[];
    final api = await LocalApi.start((request) async {
      requests.add(request.uri);
      await respond(request, {
        'cohort_id': 'c1',
        'n_leagues': 2,
        'promo_pct': 15,
        'releg_pct': 15,
        'leagues': [
          {
            'league_order': 1,
            'key': 'superfans',
            'name': 'Superfans',
            'metadata': {'color': '#ffd700', 'tier': 1},
          },
          {
            'league_order': 2,
            'key': 'league-2',
            'name': null,
            'metadata': null,
          },
        ],
      });
    });
    final sdk = ProofChain.forEndUser(
        userToken: 'jwt_fan',
        tenantId: 'tenant_slug',
        baseUrl: api.url,
        maxRetries: 0);
    addTearDown(sdk.close);

    final ladder = await sdk.fanscoreLeagues.getLadder('c/1');

    expect(requests.single.path, '/fanscore/leagues/c%2F1/ladder');
    expect(ladder.leagues.map((l) => l.key), ['superfans', 'league-2']);
    expect(ladder.leagues.first.metadata, {'color': '#ffd700', 'tier': 1});
    expect(ladder.leagues.last.name, isNull);
    expect(ladder.leagues.last.metadata, isNull);

    final standing = LeagueStandingResponse.fromJson({
      ..._standing,
      'league_key': 'champions',
      'league_metadata': {'color': '#c0c0c0'},
    });
    expect(standing.league_key, 'champions');
    expect(standing.league_metadata, {'color': '#c0c0c0'});
    expect(LeagueStandingResponse.fromJson(_standing).league_metadata, isNull);
  });
}
