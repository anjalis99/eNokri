import 'api_config.dart';

import 'api_service.dart';



class CityItem {

  final int id;

  final String name;



  const CityItem({required this.id, required this.name});



  factory CityItem.fromJson(Map<String, dynamic> json) {

    final idRaw = json['id'];

    final id = idRaw is int ? idRaw : int.tryParse(idRaw?.toString() ?? '') ?? 0;

    final name = json['name']?.toString().trim() ?? '';

    return CityItem(id: id, name: name.isNotEmpty ? name : 'City #$id');

  }

}



class LocalityItem {

  final int id;

  final String name;

  final String type;

  final String label;

  final int cityId;



  const LocalityItem({

    required this.id,

    required this.name,

    required this.type,

    required this.label,

    required this.cityId,

  });



  String get apiType => type.trim().isNotEmpty ? type.trim() : 'tehsil';



  factory LocalityItem.fromJson(Map<String, dynamic> json) {

    final idRaw = json['id'] ?? json['locality_id'] ?? json['tehsil_id'];

    final id = idRaw is int ? idRaw : int.tryParse(idRaw?.toString() ?? '') ?? 0;

    final name = (json['name'] ?? json['title'] ?? '').toString().trim();

    final type = json['type']?.toString().trim() ?? '';

    final labelRaw = json['label']?.toString().trim();

    final label = labelRaw?.isNotEmpty == true ? labelRaw! : name;

    final cityIdRaw = json['city_id'];

    final cityId = cityIdRaw is int

        ? cityIdRaw

        : int.tryParse(cityIdRaw?.toString() ?? '') ?? 0;

    return LocalityItem(

      id: id,

      name: name,

      type: type.isNotEmpty ? type : 'tehsil',

      label: label.isNotEmpty ? label : name,

      cityId: cityId,

    );

  }

}



Map<String, String> profileLocationFields({

  required CityItem city,

  required LocalityItem locality,

}) {

  return {

    'city_id': city.id.toString(),

    'locality_id': locality.id.toString(),

    'tehsil_id': locality.id.toString(),

    'locality_type': locality.apiType,

  };

}



class LocationApi {

  static Future<List<CityItem>> fetchCities(

    ApiService api, {

    String? search,

    int perPage = 722,

  }) async {

    final response = await api.get(

      ApiConfig.citiesAllEndpoint(search: search, perPage: perPage),

    );

    if (response == null || response is! Map || response['success'] != true) {

      return [];

    }

    final items = _extractItems(response);

    return items

        .whereType<Map>()

        .map((e) => CityItem.fromJson(Map<String, dynamic>.from(e)))

        .where((c) => c.id > 0 && c.name.isNotEmpty)

        .toList();

  }



  /// Tehsil + village list for a city. API requires `all=1` and caps `per_page` at 100.

  static Future<List<LocalityItem>> fetchLocalities(

    ApiService api,

    int cityId, {

    String? search,

    int perPage = 100,

  }) async {

    if (cityId <= 0) return [];



    final q = search?.trim();

    final cappedPerPage = perPage.clamp(1, 100);

    final collected = <LocalityItem>[];

    var page = 1;

    var lastPage = 1;



    do {

      final response = await api.get(

        ApiConfig.localitiesEndpoint(

          cityId,

          search: q,

          perPage: cappedPerPage,

          page: page,

        ),

      );

      if (response == null || response is! Map || response['success'] != true) {

        break;

      }



      final batch = _parseLocalityItems(response);

      collected.addAll(batch);

      lastPage = _readLastPage(response) ?? page;



      // Search results are a single page; don't paginate further.

      if (q != null && q.isNotEmpty) break;

      page++;

    } while (page <= lastPage);



    final seen = <int>{};

    return collected.where((l) {

      if (l.id <= 0 || l.label.isEmpty) return false;

      if (seen.contains(l.id)) return false;

      seen.add(l.id);

      return true;

    }).toList()

      ..sort((a, b) => a.label.toLowerCase().compareTo(b.label.toLowerCase()));

  }



  static List<dynamic> _extractItems(dynamic response) {

    if (response is List) return response;

    if (response is! Map) return const [];



    final map = Map<String, dynamic>.from(response);

    final topItems = map['items'] ?? map['localities'] ?? map['tehsils'];

    if (topItems is List) return topItems;



    final data = map['data'];

    if (data is List) return data;

    if (data is Map) {

      final nested = Map<String, dynamic>.from(data);

      final nestedItems = nested['items'] ??

          nested['localities'] ??

          nested['tehsils'] ??

          nested['data'];

      if (nestedItems is List) return nestedItems;

    }

    return const [];

  }



  static List<LocalityItem> _parseLocalityItems(dynamic response) {

    return _extractItems(response)

        .whereType<Map>()

        .map((e) => LocalityItem.fromJson(Map<String, dynamic>.from(e)))

        .where((l) => l.id > 0 && l.label.isNotEmpty)

        .toList();

  }



  static int? _readLastPage(dynamic response) {

    if (response is! Map) return null;

    final data = response['data'];

    if (data is Map) {

      final pagination = data['pagination'];

      if (pagination is Map) {

        final last = pagination['last_page'];

        if (last is int) return last;

        return int.tryParse(last?.toString() ?? '');

      }

    }

    return null;

  }

}


