import 'package:flutter/material.dart';

class AppFeatureItem {
  final int id;
  final String title;
  final String description;

  /// Admin icon name, e.g. Bootstrap `bi-send-check`.
  final String? icon;
  final String? image;
  final Color color;
  final int sortOrder;

  AppFeatureItem({
    required this.id,
    required this.title,
    required this.description,
    this.icon,
    this.image,
    required this.color,
    required this.sortOrder,
  });

  factory AppFeatureItem.fromJson(Map<String, dynamic> json) {
    return AppFeatureItem(
      id: json['id'] as int? ?? 0,
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      icon: json['icon'] as String?,
      image: json['image'] as String?,
      color: _parseColor(json['color'] as String?),
      sortOrder: json['sort_order'] as int? ?? 0,
    );
  }

  /// Flutter icon matching the admin's Bootstrap icon name.
  IconData get iconData => _bootstrapToMaterial(icon);

  static Color _parseColor(String? hex) {
    if (hex == null || hex.isEmpty) return const Color(0xFF095BAC);
    final h = hex.replaceAll('#', '');
    if (h.length == 6) {
      return Color(int.parse('FF$h', radix: 16));
    }
    if (h.length == 8) {
      return Color(int.parse(h, radix: 16));
    }
    return const Color(0xFF095BAC);
  }

  /// Maps Bootstrap icon names (as saved in admin) to Material icons.
  static IconData _bootstrapToMaterial(String? name) {
    if (name == null || name.isEmpty) return Icons.star_rounded;
    final n = name.replaceFirst('bi-', '').toLowerCase();

    const map = <String, IconData>{
      'send-check': Icons.send_rounded,
      'send': Icons.send_rounded,
      'search-heart': Icons.travel_explore_rounded,
      'search': Icons.search_rounded,
      'shield-check': Icons.verified_user_rounded,
      'shield': Icons.shield_rounded,
      'shield-lock': Icons.security_rounded,
      'check-circle': Icons.check_circle_rounded,
      'check2-circle': Icons.check_circle_rounded,
      'briefcase': Icons.work_rounded,
      'person': Icons.person_rounded,
      'person-check': Icons.how_to_reg_rounded,
      'people': Icons.people_rounded,
      'star': Icons.star_rounded,
      'heart': Icons.favorite_rounded,
      'lightning': Icons.bolt_rounded,
      'lightning-charge': Icons.bolt_rounded,
      'rocket': Icons.rocket_launch_rounded,
      'rocket-takeoff': Icons.rocket_launch_rounded,
      'graph-up': Icons.trending_up_rounded,
      'award': Icons.emoji_events_rounded,
      'trophy': Icons.emoji_events_rounded,
      'gear': Icons.settings_rounded,
      'bell': Icons.notifications_rounded,
      'chat': Icons.chat_rounded,
      'chat-dots': Icons.chat_rounded,
      'headset': Icons.support_agent_rounded,
      'clock': Icons.access_time_rounded,
      'geo-alt': Icons.location_on_rounded,
      'house': Icons.home_rounded,
      'wallet': Icons.account_balance_wallet_rounded,
      'cash': Icons.payments_rounded,
      'phone': Icons.smartphone_rounded,
      'envelope': Icons.email_rounded,
      'lock': Icons.lock_rounded,
      'unlock': Icons.lock_open_rounded,
      'eye': Icons.visibility_rounded,
      'hand-thumbs-up': Icons.thumb_up_rounded,
      'lightbulb': Icons.lightbulb_rounded,
      'globe': Icons.public_rounded,
      'building': Icons.apartment_rounded,
      'file-text': Icons.description_rounded,
      'clipboard-check': Icons.assignment_turned_in_rounded,
      'patch-check': Icons.verified_rounded,
    };

    if (map.containsKey(n)) return map[n]!;

    // Partial match fallback, e.g. "shield-fill-check" → shield entry.
    for (final entry in map.entries) {
      if (n.contains(entry.key) || entry.key.contains(n)) {
        return entry.value;
      }
    }
    return Icons.star_rounded;
  }
}

class AppAboutSection {
  final String title;
  final String description;
  final String? icon;
  final List<AppFeatureItem> features;

  AppAboutSection({
    required this.title,
    required this.description,
    this.icon,
    required this.features,
  });

  factory AppAboutSection.fromJson(Map<String, dynamic> json) {
    final rawFeatures = json['features'] as List? ?? [];
    final features = rawFeatures
        .map((e) => AppFeatureItem.fromJson(e as Map<String, dynamic>))
        .toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

    return AppAboutSection(
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      icon: json['icon'] as String?,
      features: features,
    );
  }
}
