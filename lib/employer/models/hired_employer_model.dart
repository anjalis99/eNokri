import '../utils/candidate_availability.dart';
import '../utils/candidate_premium.dart';
import '../utils/helpers.dart';

/// Hired candidate / hire record for employer app.
/// Uses `GET /employer/user-requirements?status=hired` (job requirement id).
class HiredEmployerModel {
  final String id;
  final String? userName;
  final String? category;
  final String? jobDetails;
  final String? contactPhone;
  final String? contactEmail;
  final String? status;
  final String? statusLabel;
  final String? cityName;
  final String? stateName;
  final String? profilePhoto;
  final String? hiredDateDisplay;
  final String? address;
  final String? locationLabel;
  final String? experienceLabel;
  final String? qualification;
  final DateTime? createdAt;
  final DateTime? hiredAt;
  final bool contactHidden;
  final String? availabilityTag;
  final bool isPremium;
  final String? premiumBadge;
  final Map<String, dynamic> raw;

  const HiredEmployerModel({
    required this.id,
    this.userName,
    this.category,
    this.jobDetails,
    this.contactPhone,
    this.contactEmail,
    this.status,
    this.statusLabel,
    this.cityName,
    this.stateName,
    this.profilePhoto,
    this.hiredDateDisplay,
    this.address,
    this.locationLabel,
    this.experienceLabel,
    this.qualification,
    this.createdAt,
    this.hiredAt,
    this.contactHidden = false,
    this.availabilityTag,
    this.isPremium = false,
    this.premiumBadge,
    this.raw = const {},
  });

  String get categoryLabel => (category ?? '').trim();

  String get locationDisplay {
    final label = (locationLabel ?? '').trim();
    if (label.isNotEmpty) return label;
    final parts = <String>[
      if ((cityName ?? '').trim().isNotEmpty) cityName!.trim(),
      if ((stateName ?? '').trim().isNotEmpty) stateName!.trim(),
    ];
    if (parts.isNotEmpty) return parts.join(', ');
    return (address ?? '').trim();
  }

  String get contactDisplay {
    final parts = <String>[
      if ((contactPhone ?? '').trim().isNotEmpty) contactPhone!.trim(),
      if ((contactEmail ?? '').trim().isNotEmpty) contactEmail!.trim(),
    ];
    return parts.join(' · ');
  }

  String get displayDate {
    final hired = (hiredDateDisplay ?? '').trim();
    if (hired.isNotEmpty) return Helpers.formatDisplayDateValue(hired);
    if (hiredAt != null) return Helpers.formatDate(hiredAt);
    if (createdAt != null) return Helpers.formatDate(createdAt);
    return '';
  }

  factory HiredEmployerModel.fromJson(Map<String, dynamic> json) {
    final data = CandidateAvailability.stripContact(_flatten(json));
    final categoryName = _parentCategoryName(data);
    return HiredEmployerModel(
      id: _idOf(data, json),
      userName: _str(data, const [
        'user_name',
        'full_name',
        'name',
        'candidate_name',
        'employee_name',
      ]),
      category: categoryName,
      jobDetails: _str(data, const [
        'job_details',
        'description',
        'details',
        'requirement',
        'job_title',
        'title',
      ]),
      contactPhone: _str(data, const [
        'phone',
        'mobile',
        'contact_phone',
        'contact_number',
      ]),
      contactEmail: _str(data, const ['email', 'contact_email']),
      status: _str(data, const ['status']),
      statusLabel: _str(data, const ['status_label', 'status_text']),
      cityName: _nestedName(data, 'city') ?? _str(data, const ['city_name']),
      stateName: _nestedName(data, 'state') ?? _str(data, const ['state_name']),
      profilePhoto: _str(data, const [
        'profile_photo',
        'photo',
        'avatar',
        'image',
        'profile_image',
      ]),
      hiredDateDisplay: _str(data, const [
        'hired_at_display',
        'hired_date',
        'hired_date_display',
        'hire_date',
      ]),
      address: _str(data, const ['address']),
      locationLabel: _str(data, const [
        'location_display',
        'location',
        'location_label',
        'locality_name',
      ]),
      experienceLabel: _str(data, const [
        'experience_label',
        'experience',
      ]),
      qualification: _str(data, const [
        'qualification',
        'course_name',
        'education',
      ]),
      createdAt: DateTime.tryParse(_str(data, const ['created_at']) ?? ''),
      hiredAt: DateTime.tryParse(
        _str(data, const ['hired_at', 'hired_on', 'hire_date']) ?? '',
      ),
      contactHidden: CandidateAvailability.isContactHidden(data),
      availabilityTag: CandidateAvailability.tag(data),
      isPremium: CandidatePremium.isPremium(data),
      premiumBadge: CandidatePremium.badge(data),
      raw: data,
    );
  }

  factory HiredEmployerModel.fromDetailJson(Map<String, dynamic> json) {
    final nested = json['hire'] ??
        json['hired'] ??
        json['hired_employer'] ??
        json['requirement'] ??
        json['user_requirement'] ??
        json['data'];
    if (nested is Map) {
      return HiredEmployerModel.fromJson({
        ...json,
        ...Map<String, dynamic>.from(nested),
      });
    }
    return HiredEmployerModel.fromJson(json);
  }

  HiredEmployerModel mergeWith(HiredEmployerModel other) {
    final otherHasAvailability =
        CandidateAvailability.availabilityKeys.any(other.raw.containsKey);
    final hidden = otherHasAvailability ? other.contactHidden : contactHidden;
    var mergedRaw = <String, dynamic>{...raw, ...other.raw};
    if (otherHasAvailability) mergedRaw['contact_hidden'] = hidden;
    if (hidden) mergedRaw = CandidateAvailability.stripContact(mergedRaw);
    return HiredEmployerModel(
      id: other.id.isNotEmpty ? other.id : id,
      userName: _pick(userName, other.userName),
      category: _pick(category, other.category),
      jobDetails: _pick(jobDetails, other.jobDetails),
      contactPhone: hidden ? null : _pick(contactPhone, other.contactPhone),
      contactEmail: _pick(contactEmail, other.contactEmail),
      status: _pick(status, other.status),
      statusLabel: _pick(statusLabel, other.statusLabel),
      cityName: _pick(cityName, other.cityName),
      stateName: _pick(stateName, other.stateName),
      profilePhoto: _pick(profilePhoto, other.profilePhoto),
      hiredDateDisplay: _pick(hiredDateDisplay, other.hiredDateDisplay),
      address: _pick(address, other.address),
      locationLabel: _pick(locationLabel, other.locationLabel),
      experienceLabel: _pick(experienceLabel, other.experienceLabel),
      qualification: _pick(qualification, other.qualification),
      createdAt: other.createdAt ?? createdAt,
      hiredAt: other.hiredAt ?? hiredAt,
      contactHidden: hidden,
      availabilityTag: hidden
          ? (otherHasAvailability ? other.availabilityTag : availabilityTag)
          : null,
      isPremium: CandidatePremium.hasInfo(other.raw)
          ? other.isPremium
          : isPremium,
      premiumBadge: CandidatePremium.hasInfo(other.raw)
          ? other.premiumBadge
          : premiumBadge,
      raw: mergedRaw,
    );
  }

  static String _idOf(Map<String, dynamic> data, Map<String, dynamic> json) {
    final v = data['id'] ??
        data['requirement_id'] ??
        data['job_requirement_id'] ??
        data['user_requirement_id'] ??
        json['id'];
    return v?.toString() ?? '';
  }

  static String? _str(Map<String, dynamic> data, List<String> keys) {
    for (final key in keys) {
      final v = data[key];
      if (v == null || v is Map || v is List) continue;
      final s = v.toString().trim();
      if (s.isNotEmpty && s.toLowerCase() != 'null') return s;
    }
    return null;
  }

  static String? _parentCategoryName(Map<String, dynamic> data) {
    final explicitParent = _str(data, const [
      'category_name_parent',
      'parent_category_name',
    ]) ?? _nestedName(data, 'parent_category');
    if (explicitParent != null) return explicitParent;

    final subcategory = data['subcategory'] ?? data['sub_category'];
    if (subcategory is Map<String, dynamic>) {
      final parent = _nestedName(subcategory, 'parent_category') ??
          _nestedName(subcategory, 'category') ??
          _nestedName(subcategory, 'parent');
      if (parent != null) return parent;
    }

    final subcategoryName = _nestedName(data, 'subcategory') ??
        _nestedName(data, 'sub_category') ??
        _str(data, const ['subcategory_name', 'sub_category_name']);
    for (final key in const ['job_category_name', 'job_category', 'category_name', 'category']) {
      final name = _nestedName(data, key);
      if (name != null && name.toLowerCase() != subcategoryName?.toLowerCase()) {
        return name;
      }
    }
    return null;
  }

  static String? _nestedName(Map<String, dynamic> data, String key) {
    final v = data[key];
    if (v is Map) {
      final m = Map<String, dynamic>.from(v);
      return _str(m, const ['name', 'title', 'label']);
    }
    if (v is String && v.trim().isNotEmpty) return v.trim();
    return null;
  }

  static String? _pick(String? a, String? b) {
    if (b != null && b.trim().isNotEmpty) return b;
    return a;
  }

  static Map<String, dynamic> _flatten(Map<String, dynamic> json) {
    final data = Map<String, dynamic>.from(json);
    for (final key in [
      'user',
      'candidate',
      'employee',
      'profile',
      'user_profile',
      'requirement',
      'user_requirement',
      'hire',
      'hired',
      'employer',
    ]) {
      final block = json[key];
      if (block is Map) {
        final map = Map<String, dynamic>.from(block);
        for (final entry in map.entries) {
          data.putIfAbsent(entry.key, () => entry.value);
        }
        data[key] = map;
      }
    }
    return data;
  }
}
