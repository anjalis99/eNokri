class CertificationModel {
  final int id;
  final String name;
  final String slug;
  final String? documentUrl; // Only set when fetched from profile

  CertificationModel({
    required this.id,
    required this.name,
    required this.slug,
    this.documentUrl,
  });

  factory CertificationModel.fromJson(Map<String, dynamic> json) {
    return CertificationModel(
      id: (json['id'] as num).toInt(),
      name: json['name']?.toString() ?? '',
      slug: json['slug']?.toString() ?? '',
      documentUrl: json['document']?.toString(),
    );
  }
}
