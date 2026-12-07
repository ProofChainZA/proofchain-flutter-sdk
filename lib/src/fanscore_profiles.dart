import 'http.dart';
import 'json.dart';
import 'models.dart';

class FanscoreProfilesClient {
  final HttpClient http;
  FanscoreProfilesClient(this.http);

  /// Reads the signed-in fan's FanScore profile (`GET /fanscore/me`) as the
  /// raw envelope: `profile` plus one entry per block the profile enables.
  ///
  /// [profile] picks a profile slug; omitted means the tenant's default.
  /// Requires end-user auth (`ProofChain.forEndUser`).
  Future<JsonMap> getMyProfile({String? profile}) async => asJsonMap(
        await http.get('/fanscore/me', {
          if (profile != null) 'profile': profile,
        }),
      );

  /// Reads the signed-in fan's badge and league blocks from `GET /fanscore/me`:
  /// current badge with its stable `key` and `metadata`, the next badge,
  /// points needed, progress and the full ladder.
  ///
  /// `tier` / `league` are null unless the profile enables those blocks.
  Future<FanScoreBadgeBlocks> getMyBadges({String? profile}) async =>
      FanScoreBadgeBlocks.fromJson(await getMyProfile(profile: profile));
}
