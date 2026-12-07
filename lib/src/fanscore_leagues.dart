// Field names keep the API's snake_case, as in models.dart.
// ignore_for_file: non_constant_identifier_names

import 'http.dart';
import 'json.dart';
import 'models.dart';

class FanscoreLeaguesClient {
  final HttpClient http;
  FanscoreLeaguesClient(this.http);

  /// The signed-in fan's live standing in their current league for [cohortId]
  /// (`GET /fanscore/leagues/{cohortId}/me/standing`): rank, projected zone,
  /// places from promotion / above relegation, last month's result and the
  /// fans either side.
  ///
  /// [around] is the number of fans returned either side of the caller (0-10,
  /// server default 2). Requires end-user auth. A fan who has scored but has
  /// not been placed in a league yet gets a [LeagueStandingResponse.provisional]
  /// standing; throws a 404 `ProofChainError` when the fan has no league and
  /// no score this month.
  Future<LeagueStandingResponse> getMyStanding(String cohortId,
          {int? around}) async =>
      decodeModel(
        await http
            .get('/fanscore/leagues/${encodeComponent(cohortId)}/me/standing', {
          if (around != null) 'around': around,
        }),
        LeagueStandingResponse.fromJson,
      );

  /// A cohort's leagues, top first, with each league's stable `key`, display
  /// `name` and `metadata` (`GET /fanscore/leagues/{cohortId}/ladder`) — for
  /// drawing the league path. Works with end-user or API-key auth. Throws a
  /// 404 `ProofChainError` when the cohort has no active league config.
  Future<LeagueLadderResponse> getLadder(String cohortId) async => decodeModel(
        await http.get('/fanscore/leagues/${encodeComponent(cohortId)}/ladder'),
        LeagueLadderResponse.fromJson,
      );
}

/// A cohort's leagues, top first.
///
/// Backed by the decoded JSON map; [toJson] returns it unchanged.
class LeagueLadderResponse implements JsonModel {
  final JsonMap _json;
  LeagueLadderResponse.fromJson(JsonMap json) : _json = json;

  String get cohort_id => _json['cohort_id'] as String;
  int get n_leagues => _json['n_leagues'] as int;
  int get promo_pct => _json['promo_pct'] as int;
  int get releg_pct => _json['releg_pct'] as int;

  /// Top league first.
  List<LeagueLadderEntry> get leagues =>
      decodeList(_json['leagues'], LeagueLadderEntry.fromJson);

  @override
  JsonMap toJson() => _json;
}

/// One league on a cohort's ladder.
class LeagueLadderEntry implements JsonModel {
  final JsonMap _json;
  LeagueLadderEntry.fromJson(JsonMap json) : _json = json;

  /// 1 is the top league.
  int get league_order => _json['league_order'] as int;

  /// Stable league id apps match art and translations on; survives renames.
  String? get key => _json['key'] as String?;
  String? get name => _json['name'] as String?;

  /// Admin-defined display data; null when unset.
  Map<String, Object?>? get metadata =>
      _json['metadata'] == null ? null : asJsonMap(_json['metadata']);

  @override
  JsonMap toJson() => _json;
}

/// The caller's league table position for the month being competed.
///
/// Backed by the decoded JSON map; [toJson] returns it unchanged.
class LeagueStandingResponse implements JsonModel {
  final JsonMap _json;
  LeagueStandingResponse.fromJson(JsonMap json) : _json = json;

  String get cohort_id => _json['cohort_id'] as String;

  /// First day of the month being competed (`YYYY-MM-DD`).
  String get month => _json['month'] as String;

  /// The month has closed and is awaiting settlement (~36h after month end).
  bool get is_final => _json['is_final'] as bool;
  String? get computed_at => _json['computed_at'] as String?;
  int get n_leagues => _json['n_leagues'] as int;

  /// True for a fan who has scored but has not been placed in a league yet
  /// (placement happens when the month settles). [league_order] is then the
  /// league they would be placed in if the month ended now, [rank] is where
  /// their score sits in that league's table, [zone] is always `safe`, and
  /// the promotion/relegation fields, [rank_change] and [previous] are null.
  bool get provisional => _json['provisional'] as bool? ?? false;

  /// Provisional only: the score that would place the fan one league higher;
  /// null in the top league.
  num? get placement_cutoff_score => _json['placement_cutoff_score'] as num?;

  /// 1 is the top league; [n_leagues] is the bottom.
  int get league_order => _json['league_order'] as int;
  String? get league_name => _json['league_name'] as String?;

  /// Stable league id; match league art and translations on this rather
  /// than the name.
  String? get league_key => _json['league_key'] as String?;

  /// Admin-defined display data for the league; null when unset.
  Map<String, Object?>? get league_metadata => _json['league_metadata'] == null
      ? null
      : asJsonMap(_json['league_metadata']);

  /// All fans in the league, including those who have not scored this month.
  int get league_size => _json['league_size'] as int;

  /// Fans who have scored this month; only they can be promoted or relegated.
  int get scored_count => _json['scored_count'] as int;
  int get rank => _json['rank'] as int;
  num get score => _json['score'] as num;

  /// Projected zone if the month ended now. Unscored fans are always `safe`.
  LeagueZone get zone => _json['zone'] as String;
  int get promotion_zone_size => _json['promotion_zone_size'] as int;
  int get relegation_zone_size => _json['relegation_zone_size'] as int;

  /// Places to climb into the promotion zone; 0 inside it, null in the top
  /// league or when [provisional].
  int? get places_from_promotion => _json['places_from_promotion'] as int?;

  /// Score of the lowest fan currently in the promotion zone.
  num? get promotion_cutoff_score => _json['promotion_cutoff_score'] as num?;

  /// Places of cushion above the relegation zone; 0 inside it, null in the
  /// bottom league or before scoring.
  int? get places_above_relegation => _json['places_above_relegation'] as int?;

  /// `previous.rank - rank` when the fan is in the same league as last month
  /// (positive = moved up); null after a promotion, relegation or as a
  /// newcomer (use `previous.moved` then).
  int? get rank_change => _json['rank_change'] as int?;
  LeaguePreviousStanding? get previous => _json['previous'] == null
      ? null
      : LeaguePreviousStanding.fromJson(asJsonMap(_json['previous']));

  /// The caller's row plus up to `around` fans either side.
  List<LeagueStandingRow> get neighbours =>
      decodeList(_json['neighbours'], LeagueStandingRow.fromJson);

  @override
  JsonMap toJson() => _json;
}

/// One fan in the caller's league table for the month being competed.
class LeagueStandingRow implements JsonModel {
  final JsonMap _json;
  LeagueStandingRow.fromJson(JsonMap json) : _json = json;

  int get rank => _json['rank'] as int;
  String get fan_id => _json['fan_id'] as String;
  String? get display_name => _json['display_name'] as String?;
  String? get country => _json['country'] as String?;
  String? get avatar_url => _json['avatar_url'] as String?;
  num get score => _json['score'] as num;
  LeagueZone get zone => _json['zone'] as String;

  /// True for the signed-in fan's own row.
  bool get is_me => _json['is_me'] as bool;

  @override
  JsonMap toJson() => _json;
}

/// The caller's result in the last settled month.
class LeaguePreviousStanding implements JsonModel {
  final JsonMap _json;
  LeaguePreviousStanding.fromJson(JsonMap json) : _json = json;

  /// Settled month (`YYYY-MM-DD`).
  String get month => _json['month'] as String;

  /// League competed in that month; null if the fan was seeded as a newcomer.
  int? get league_order => _json['league_order'] as int?;
  String? get league_name => _json['league_name'] as String?;
  String? get league_key => _json['league_key'] as String?;

  /// Final rank inside that league; null for newcomers.
  int? get rank => _json['rank'] as int?;
  int? get league_size => _json['league_size'] as int?;
  LeagueZone get zone => _json['zone'] as String;
  LeagueMovement get moved => _json['moved'] as String;
  num get monthly_percentile => _json['monthly_percentile'] as num;

  /// League that result placed the fan in (their current league).
  int get new_league_order => _json['new_league_order'] as int;

  @override
  JsonMap toJson() => _json;
}
