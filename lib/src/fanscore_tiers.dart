import 'http.dart';
import 'json.dart';
import 'models.dart';

class FanscoreTiersClient {
  final HttpClient http;
  FanscoreTiersClient(this.http);

  /// Lists the tenant's tier ladders, including each badge's `key` and
  /// `metadata`.
  ///
  /// Inactive ladders are excluded unless [includeInactive] is true. Works
  /// with a tenant API key or end-user JWT auth (`userToken` + `tenantId`,
  /// e.g. via `ProofChain.forEndUser`).
  Future<List<FanScoreTierSet>> listTiers({bool? includeInactive}) async =>
      decodeList(
        await http.get('/fanscore/tiers', {
          if (includeInactive != null)
            'include_inactive': includeInactive.toString(),
        }),
        FanScoreTierSet.fromJson,
      );

  /// Gets one tier ladder by id; 404 if it does not exist or belongs to
  /// another tenant.
  ///
  /// Works with a tenant API key or end-user JWT auth.
  Future<FanScoreTierSet> getTierSet(String tierSetId) async => decodeModel(
        await http.get('/fanscore/tiers/${encodeComponent(tierSetId)}'),
        FanScoreTierSet.fromJson,
      );
}
