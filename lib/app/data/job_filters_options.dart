/// Parsed response from GET /jobs/filters/options
class JobFiltersOptions {
  final List<FilterCity> cities;
  final List<FilterCategory> categories;
  final List<FilterJobType> jobTypes;

  const JobFiltersOptions({
    this.cities = const [],
    this.categories = const [],
    this.jobTypes = const [],
  });

  factory JobFiltersOptions.fromJson(Map<String, dynamic> data) {
    final citiesRaw = data['cities'] as List? ?? [];
    final catsRaw = data['categories'] as List? ?? [];
    final typesRaw = data['job_types'] as List? ?? [];

    return JobFiltersOptions(
      cities: citiesRaw
          .map((e) => FilterCity.fromJson(e as Map<String, dynamic>))
          .toList(),
      categories: catsRaw
          .map((e) => FilterCategory.fromJson(e as Map<String, dynamic>))
          .toList(),
      jobTypes: typesRaw
          .map((e) => FilterJobType.fromJson(e))
          .toList(),
    );
  }
}

class FilterCity {
  final int id;
  final String name;

  const FilterCity({required this.id, required this.name});

  factory FilterCity.fromJson(Map<String, dynamic> json) {
    final idRaw = json['id'] ?? json['city_id'];
    final id = idRaw is int ? idRaw : int.tryParse(idRaw?.toString() ?? '') ?? 0;
    final name = (json['name'] ??
            json['city'] ??
            json['city_name'] ??
            json['location'])
        ?.toString()
        .trim();
    return FilterCity(
      id: id,
      name: name?.isNotEmpty == true ? name! : 'City #$id',
    );
  }
}

class FilterCategory {
  final int id;
  final String name;
  final List<FilterSubcategory> subcategories;

  const FilterCategory({
    required this.id,
    required this.name,
    this.subcategories = const [],
  });

  factory FilterCategory.fromJson(Map<String, dynamic> json) {
    final subs = json['subcategories'] as List? ?? [];
    return FilterCategory(
      id: json['id'] as int,
      name: json['name']?.toString() ?? '',
      subcategories: subs
          .map((e) => FilterSubcategory.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class FilterSubcategory {
  final int id;
  final String name;

  const FilterSubcategory({required this.id, required this.name});

  factory FilterSubcategory.fromJson(Map<String, dynamic> json) {
    return FilterSubcategory(
      id: json['id'] as int,
      name: json['name']?.toString() ?? '',
    );
  }
}

class FilterJobType {
  final String value;
  final String label;

  const FilterJobType({required this.value, required this.label});

  factory FilterJobType.fromJson(dynamic json) {
    if (json is String) {
      return FilterJobType(value: json, label: _labelForJobType(json));
    }
    final map = json as Map<String, dynamic>;
    final value = (map['value'] ?? map['id'] ?? map['key'])?.toString() ?? '';
    final label = (map['label'] ?? map['name'] ?? value).toString();
    return FilterJobType(value: value, label: label);
  }

  static String _labelForJobType(String value) {
    return value
        .replaceAll('_', ' ')
        .split(' ')
        .map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
  }
}
