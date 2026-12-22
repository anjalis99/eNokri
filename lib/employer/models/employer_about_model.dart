import 'package:flutter/material.dart';

class EmployerFeatureItem {
  final int id;
  final String title;
  final String description;
  final String? icon;
  final String? image;
  final Color color;
  final int sortOrder;

  const EmployerFeatureItem({
    required this.id,
    required this.title,
    required this.description,
    this.icon,
    this.image,
    required this.color,
    required this.sortOrder,
  });

  factory EmployerFeatureItem.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    final id = rawId is int
        ? rawId
        : int.tryParse(rawId?.toString() ?? '') ?? 0;
    final rawSort = json['sort_order'];
    final sortOrder = rawSort is int
        ? rawSort
        : int.tryParse(rawSort?.toString() ?? '') ?? 0;

    return EmployerFeatureItem(
      id: id,
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      icon: json['icon']?.toString(),
      image: json['image']?.toString(),
      color: _parseColor(json['color']?.toString()),
      sortOrder: sortOrder,
    );
  }

  IconData get materialIcon => mapBootstrapIcon(icon);

  bool get hasImage => image != null && image!.trim().isNotEmpty;
}

class EmployerAboutModel {
  final String title;
  final String subtitle;
  final String description;
  final String? icon;
  final List<EmployerFeatureItem> features;

  const EmployerAboutModel({
    required this.title,
    required this.subtitle,
    required this.description,
    this.icon,
    required this.features,
  });

  factory EmployerAboutModel.fromJson(Map<String, dynamic> json) {
    final rawFeatures = json['features'] as List<dynamic>? ?? [];
    final features = rawFeatures
        .whereType<Map>()
        .map((e) => EmployerFeatureItem.fromJson(Map<String, dynamic>.from(e)))
        .toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

    return EmployerAboutModel(
      title: json['title']?.toString() ?? '',
      subtitle: json['subtitle']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      icon: json['icon']?.toString(),
      features: features,
    );
  }
}

Color _parseColor(String? hex) {
  if (hex == null || hex.isEmpty) return const Color(0xFF095BAC);
  var value = hex.trim();
  if (value.startsWith('#')) value = value.substring(1);
  if (value.length == 6) value = 'FF$value';
  final parsed = int.tryParse(value, radix: 16);
  if (parsed == null) return const Color(0xFF095BAC);
  return Color(parsed);
}

/// Maps Bootstrap icon class names (e.g. bi-people) to Material icons.
IconData mapBootstrapIcon(String? name) {
  var key = (name ?? '').toLowerCase().trim().replaceAll('_', '-');
  // Normalise: strip "bi bi-people" / "bi-people-fill" variants
  key = key.replaceAll(RegExp(r'^bi\s+'), '');
  if (!key.startsWith('bi-') && key.isNotEmpty) key = 'bi-$key';
  key = key.replaceAll(RegExp(r'-fill$'), '');

  switch (key) {
    case 'bi-patch-check':
    case 'bi-check-circle':
    case 'bi-check2-circle':
    case 'bi-check-square':
    case 'bi-check':
      return Icons.verified_outlined;
    case 'bi-people':
    case 'bi-person':
    case 'bi-person-check':
    case 'bi-person-circle':
    case 'bi-person-badge':
    case 'bi-person-plus':
      return Icons.people_alt_outlined;
    case 'bi-shield-check':
    case 'bi-shield':
    case 'bi-shield-lock':
    case 'bi-shield-shaded':
    case 'bi-lock':
      return Icons.shield_outlined;
    case 'bi-briefcase':
      return Icons.work_outline_rounded;
    case 'bi-lightning':
    case 'bi-lightning-charge':
      return Icons.bolt_rounded;
    case 'bi-star':
    case 'bi-stars':
      return Icons.star_outline_rounded;
    case 'bi-geo-alt':
    case 'bi-geo':
    case 'bi-pin-map':
      return Icons.location_on_outlined;
    case 'bi-search':
      return Icons.search_rounded;
    case 'bi-bell':
      return Icons.notifications_none_rounded;
    case 'bi-chat':
    case 'bi-chat-dots':
    case 'bi-chat-left-text':
      return Icons.chat_bubble_outline_rounded;
    case 'bi-telephone':
    case 'bi-phone':
      return Icons.phone_outlined;
    case 'bi-envelope':
      return Icons.email_outlined;
    case 'bi-graph-up':
    case 'bi-graph-up-arrow':
    case 'bi-bar-chart':
      return Icons.trending_up_rounded;
    case 'bi-clock':
    case 'bi-clock-history':
      return Icons.access_time_rounded;
    case 'bi-gear':
    case 'bi-sliders':
      return Icons.settings_outlined;
    case 'bi-house':
    case 'bi-building':
      return Icons.business_outlined;
    case 'bi-wallet':
    case 'bi-wallet2':
    case 'bi-cash':
    case 'bi-currency-rupee':
      return Icons.account_balance_wallet_outlined;
    case 'bi-file-text':
    case 'bi-file-earmark-text':
    case 'bi-clipboard-check':
      return Icons.description_outlined;
    case 'bi-hand-thumbs-up':
      return Icons.thumb_up_outlined;
    case 'bi-heart':
      return Icons.favorite_outline_rounded;
    case 'bi-award':
    case 'bi-trophy':
      return Icons.emoji_events_outlined;
    case 'bi-rocket':
    case 'bi-rocket-takeoff':
      return Icons.rocket_launch_outlined;
    case 'bi-globe':
    case 'bi-globe2':
      return Icons.public_rounded;
    case 'bi-eye':
      return Icons.visibility_outlined;
    case 'bi-headset':
      return Icons.support_agent_rounded;
    default:
      return Icons.info_outline_rounded;
  }
}
