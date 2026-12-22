import '../constants/api_constants.dart';
import '../core/base_repository.dart';

class LocationRepository extends BaseRepository {
  static List<Map<String, dynamic>>? _allCitiesCache;
  static Future<List<Map<String, dynamic>>>? _allCitiesInFlight;

  Future<List<Map<String, dynamic>>> getStates({int perPage = 50}) async {
    final res = await client.get(
      ApiConstants.states,
      queryParams: {'per_page': perPage},
    );
    return _parseItems(res);
  }

  /// Cities filtered by state (used by create-job flow).
  Future<List<Map<String, dynamic>>> getCities(
    String stateId, {
    int perPage = 50,
  }) async {
    final res = await client.get(
      ApiConstants.cities,
      queryParams: {'state_id': stateId, 'per_page': perPage},
    );
    return _parseItems(res);
  }

  /// Flat list of all cities (no state). Profile / signup.
  Future<List<Map<String, dynamic>>> getAllCities({
    String? search,
    int perPage = 100,
  }) async {
    final q = search?.trim();
    // Only cache the unfiltered full list.
    if (q == null || q.isEmpty) {
      if (_allCitiesCache != null && _allCitiesCache!.isNotEmpty) {
        return List<Map<String, dynamic>>.from(_allCitiesCache!);
      }
      if (_allCitiesInFlight != null) {
        return List<Map<String, dynamic>>.from(await _allCitiesInFlight!);
      }
      final future = _fetchAllCities(perPage: perPage);
      _allCitiesInFlight = future;
      try {
        final list = await future;
        _allCitiesCache = list;
        return List<Map<String, dynamic>>.from(list);
      } finally {
        _allCitiesInFlight = null;
      }
    }

    return _fetchAllCities(search: q, perPage: perPage);
  }

  Future<List<Map<String, dynamic>>> _fetchAllCities({
    String? search,
    int perPage = 100,
  }) async {
    final queryParams = <String, dynamic>{
      'all': 1,
      'per_page': perPage,
    };
    final q = search?.trim();
    if (q != null && q.isNotEmpty) {
      queryParams['search'] = q;
    }
    final res = await client.get(
      ApiConstants.cities,
      queryParams: queryParams,
    );
    return _parseItems(res);
  }

  /// Tehsil + village merged for a city.
  /// API rejects `per_page` above 100 (HTTP 422).
  Future<List<Map<String, dynamic>>> getLocalities(
    String cityId, {
    String? search,
    int perPage = 100,
  }) async {
    final queryParams = <String, dynamic>{
      'city_id': cityId,
      'all': 1,
      'per_page': perPage.clamp(1, 100),
    };
    final q = search?.trim();
    if (q != null && q.isNotEmpty) {
      queryParams['search'] = q;
    }
    final res = await client.get(
      ApiConstants.localities,
      queryParams: queryParams,
    );
    return _parseItems(res);
  }

  List<Map<String, dynamic>> _parseItems(dynamic res) {
    final raw = _extractItemsList(res);
    if (raw == null) return [];
    return raw
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList()
      ..sort(
        (a, b) => _itemLabel(a).compareTo(_itemLabel(b)),
      );
  }

  /// Handles common API shapes:
  /// `{data:{items:[]}}`, `{data:[]}`, `{items:[]}`, top-level `[]`.
  List? _extractItemsList(dynamic res) {
    if (res is List) return res;
    if (res is! Map) return null;
    final map = Map<String, dynamic>.from(res);

    final topItems = map['items'] ?? map['localities'] ?? map['tehsils'];
    if (topItems is List) return topItems;

    final data = map['data'];
    if (data is List) return data;
    if (data is Map) {
      final nested = Map<String, dynamic>.from(data);
      final nestedItems =
          nested['items'] ?? nested['localities'] ?? nested['tehsils'] ?? nested['data'];
      if (nestedItems is List) return nestedItems;
    }
    return null;
  }

  String _itemLabel(Map<String, dynamic> item) {
    final label = item['label']?.toString().trim();
    if (label != null && label.isNotEmpty) return label;
    final name = item['name']?.toString().trim();
    if (name != null && name.isNotEmpty) return name;
    return item['title']?.toString().trim() ?? '';
  }
}
