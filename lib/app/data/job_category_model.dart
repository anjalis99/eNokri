import '../utils/app_utils.dart';

class SubcategoryModel {
  final int id;
  final String name;
  final String slug;
  final String? image;

  /// Parent job-category id from API (`job_category_id` on subcategory).
  final int jobCategoryId;

  SubcategoryModel({
    required this.id,
    required this.name,
    required this.slug,
    this.image,
    this.jobCategoryId = 0,
  });

  factory SubcategoryModel.fromJson(Map<String, dynamic> json) {
    final idRaw = json['id'];
    final id = idRaw is int
        ? idRaw
        : int.tryParse(idRaw?.toString() ?? '') ?? 0;
    final parentRaw = json['job_category_id'] ?? json['parent_id'];
    final parentId = parentRaw is int
        ? parentRaw
        : int.tryParse(parentRaw?.toString() ?? '') ?? 0;
    return SubcategoryModel(
      id: id,
      name: json['name']?.toString() ?? '',
      slug: json['slug']?.toString() ?? '',
      image: json['image']?.toString(),
      jobCategoryId: parentId,
    );
  }
}

class JobCategory {
  final int id;
  final String name;
  final String slug;
  final String? image;
  final List<SubcategoryModel> subcategories;

  /// English label; the API keeps it in `description` (`name` is Hindi).
  final String nameEn;

  JobCategory({
    required this.id,
    required this.name,
    required this.slug,
    this.image,
    required this.subcategories,
    this.nameEn = '',
  });

  /// Name in the current app language.
  String get displayName =>
      AppUtils.isEnglishUi && nameEn.isNotEmpty ? nameEn : name;

  static String _englishName(dynamic description) {
    final text = description?.toString().trim() ?? '';
    if (text.isEmpty || text.length > 40 || AppUtils.hasDevanagari(text)) {
      return '';
    }
    return text;
  }

  factory JobCategory.fromJson(Map<String, dynamic> json) {
    final subsJson =
        json['subcategories'] ?? json['children'] ?? json['sub_categories'];
    final idRaw = json['id'];
    final id = idRaw is int
        ? idRaw
        : int.tryParse(idRaw?.toString() ?? '') ?? 0;
    final subs = (subsJson is List)
        ? subsJson
            .whereType<Map>()
            .map(
              (e) => SubcategoryModel.fromJson(Map<String, dynamic>.from(e)),
            )
            .where((s) => s.id > 0 && s.name.trim().isNotEmpty)
            .map(
              (s) => s.jobCategoryId > 0
                  ? s
                  : SubcategoryModel(
                      id: s.id,
                      name: s.name,
                      slug: s.slug,
                      image: s.image,
                      jobCategoryId: id,
                    ),
            )
            .toList()
        : <SubcategoryModel>[];
    return JobCategory(
      id: id,
      name: json['name']?.toString() ?? '',
      slug: json['slug']?.toString() ?? '',
      image: json['image']?.toString(),
      subcategories: subs,
      nameEn: _englishName(json['description']),
    );
  }
}
