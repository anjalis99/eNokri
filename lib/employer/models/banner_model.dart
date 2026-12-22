class BannerModel {
  final int id;
  final String title;
  final String? subtitle;
  final String? image;
  final String? redirectUrl;
  final String type;
  final String? typeLabel;

  const BannerModel({
    required this.id,
    required this.title,
    this.subtitle,
    this.image,
    this.redirectUrl,
    required this.type,
    this.typeLabel,
  });

  factory BannerModel.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    final id = rawId is int
        ? rawId
        : int.tryParse(rawId?.toString() ?? '') ?? 0;

    return BannerModel(
      id: id,
      title: json['title']?.toString() ?? '',
      subtitle: json['subtitle']?.toString(),
      image: json['image']?.toString(),
      redirectUrl: json['redirect_url']?.toString(),
      type: json['type']?.toString() ?? '',
      typeLabel: json['type_label']?.toString(),
    );
  }
}
