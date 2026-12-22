import 'package:get/get.dart';

import '../localization/translation_keys.dart';
import '../utils/candidate_availability.dart';
import '../utils/candidate_premium.dart';
import '../utils/helpers.dart';

class UserRequirementModel {
  final String id;
  final String? userName;
  final String? category;
  final int? categoryId;
  final String? jobDetails;
  final String? contactPhone;
  final String? contactEmail;
  final String? status;
  final String? statusLabel;
  final String? requestDateDisplay;
  final String? cityName;
  final String? stateName;
  final int? cityId;
  final DateTime? createdAt;
  final String? profilePhoto;
  final String? rejectionReason;
  final bool canShortlist;
  final bool canReject;
  final bool canHire;
  final String? experienceLabel;
  final String? qualification;
  final String? bio;
  final String? applicationMessage;
  final String? address;
  final String? locationLabel;
  final List<String> skills;
  final List<String> categories;
  final List<String> preferences;
  final bool contactHidden;
  final String? availabilityTag;
  final bool isPremium;
  final String? premiumBadge;
  final Map<String, dynamic> raw;

  const UserRequirementModel({
    required this.id,
    this.userName,
    this.category,
    this.categoryId,
    this.jobDetails,
    this.contactPhone,
    this.contactEmail,
    this.status,
    this.statusLabel,
    this.requestDateDisplay,
    this.cityName,
    this.stateName,
    this.cityId,
    this.createdAt,
    this.profilePhoto,
    this.rejectionReason,
    this.canShortlist = false,
    this.canReject = false,
    this.canHire = false,
    this.experienceLabel,
    this.qualification,
    this.bio,
    this.applicationMessage,
    this.address,
    this.locationLabel,
    this.skills = const [],
    this.categories = const [],
    this.preferences = const [],
    this.contactHidden = false,
    this.availabilityTag,
    this.isPremium = false,
    this.premiumBadge,
    this.raw = const {},
  });

  String get normalizedStatus {
    // Hire markers beat requirement listing status ("active").
    if (_hasHireMarker(raw) || _looksHired(status) || _looksHired(statusLabel)) {
      return 'hired';
    }

    final parsed = _parseStatus(raw, raw);
    if (parsed != null) {
      final lower = parsed.toLowerCase();
      if (lower.contains('shortlist')) return 'shortlisted';
      if (lower.contains('reject')) return 'rejected';
      if (lower.contains('hire')) return 'hired';
      if (!_isListingStatus(lower)) return lower;
    }

    final rawStatus = (status ?? statusLabel ?? '').toLowerCase().trim();
    if (rawStatus.isEmpty) return 'pending';
    if (rawStatus.contains('shortlist')) return 'shortlisted';
    if (rawStatus.contains('reject')) return 'rejected';
    if (rawStatus.contains('hire')) return 'hired';
    if (_isListingStatus(rawStatus)) return 'pending';
    return rawStatus;
  }

  static bool _looksHired(String? value) {
    final s = (value ?? '').toLowerCase().trim();
    return s.contains('hire');
  }

  /// Public helper for controllers — hired_employer_id / hired_at / hire status.
  static bool hasHireMarker(Map<String, dynamic> data) => _hasHireMarker(data);

  static bool _hasHireMarker(Map<String, dynamic> data) {
    final hiredEmp = data['hired_employer_id']?.toString().trim() ?? '';
    if (hiredEmp.isNotEmpty &&
        hiredEmp.toLowerCase() != 'null' &&
        hiredEmp != '0') {
      return true;
    }
    final hiredAt = data['hired_at']?.toString().trim() ?? '';
    if (hiredAt.isNotEmpty && hiredAt.toLowerCase() != 'null') {
      return true;
    }
    final employerAction = data['employer_action'];
    if (employerAction is Map &&
        _looksHired(employerAction['status']?.toString())) {
      return true;
    }
    for (final key in [
      'employer_status',
      'hire_status',
      'application_status',
      'status_tab',
      'action_status',
    ]) {
      if (_looksHired(data[key]?.toString())) return true;
    }
    final actions = data['actions'];
    if (actions is Map && _looksHired(actions['status']?.toString())) {
      return true;
    }
    final pivot = data['pivot'];
    if (pivot is Map && _looksHired(pivot['status']?.toString())) {
      return true;
    }
    return false;
  }

  UserRequirementModel mergeWith(UserRequirementModel other) {
    final mergedStatus = _pickStatus(status, other.status);
    final mergedLabel = _isTerminalStatus(mergedStatus)
        ? (_pick(statusLabel, other.statusLabel) ?? mergedStatus)
        : _pick(statusLabel, other.statusLabel);
    final terminal = _isTerminalStatus(mergedStatus) ||
        _isTerminalStatus(mergedLabel);
    final otherHasAvailability =
        CandidateAvailability.availabilityKeys.any(other.raw.containsKey);
    final hidden = otherHasAvailability ? other.contactHidden : contactHidden;
    var mergedRaw = <String, dynamic>{...raw, ...other.raw};
    if (otherHasAvailability) mergedRaw['contact_hidden'] = hidden;
    if (hidden) mergedRaw = CandidateAvailability.stripContact(mergedRaw);
    final otherHasPremium = CandidatePremium.hasInfo(other.raw);

    return UserRequirementModel(
      id: id.isNotEmpty ? id : other.id,
      userName: _pick(userName, other.userName),
      category: _pick(category, other.category),
      categoryId: other.categoryId ?? categoryId,
      jobDetails: _pick(jobDetails, other.jobDetails),
      // A hidden contact must clear any phone kept from an earlier payload.
      contactPhone: hidden ? null : _pick(contactPhone, other.contactPhone),
      contactEmail: _pick(contactEmail, other.contactEmail),
      status: mergedStatus,
      statusLabel: mergedLabel,
      requestDateDisplay: _pick(requestDateDisplay, other.requestDateDisplay),
      cityName: _pick(cityName, other.cityName),
      stateName: _pick(stateName, other.stateName),
      cityId: other.cityId ?? cityId,
      createdAt: other.createdAt ?? createdAt,
      profilePhoto: _pick(profilePhoto, other.profilePhoto),
      rejectionReason: _pick(rejectionReason, other.rejectionReason),
      // Never revive actions after hire/reject (OR flags were re-enabling Hire).
      canShortlist: terminal ? false : (other.canShortlist || canShortlist),
      canReject: terminal ? false : (other.canReject || canReject),
      canHire: terminal ? false : (other.canHire || canHire),
      experienceLabel: _pick(experienceLabel, other.experienceLabel),
      qualification: _pick(qualification, other.qualification),
      bio: _pick(bio, other.bio),
      applicationMessage: _pick(applicationMessage, other.applicationMessage),
      address: _pick(address, other.address),
      locationLabel: _pick(locationLabel, other.locationLabel),
      skills: other.skills.isNotEmpty ? other.skills : skills,
      categories: other.categories.isNotEmpty ? other.categories : categories,
      preferences:
          other.preferences.isNotEmpty ? other.preferences : preferences,
      contactHidden: hidden,
      availabilityTag: hidden
          ? (otherHasAvailability ? other.availabilityTag : availabilityTag)
          : null,
      isPremium: otherHasPremium ? other.isPremium : isPremium,
      premiumBadge: otherHasPremium ? other.premiumBadge : premiumBadge,
      raw: mergedRaw,
    );
  }

  /// Prefer terminal (hired/rejected) and shortlisted over stale listing status.
  static String? _pickStatus(String? local, String? api) {
    if (_isTerminalStatus(local) && !_isTerminalStatus(api)) return local;
    if (_isTerminalStatus(api)) return api;
    if (_isShortlistedStatus(local) && _isListingStatus(api)) return local;
    if (_isShortlistedStatus(api)) return api;
    return _pick(local, api);
  }

  static bool _isTerminalStatus(String? value) {
    final raw = (value ?? '').toLowerCase().trim();
    if (raw.isEmpty) return false;
    return raw.contains('hire') || raw.contains('reject');
  }

  static bool _isShortlistedStatus(String? value) {
    final raw = (value ?? '').toLowerCase().trim();
    return raw.contains('shortlist') || raw == 'under_review' || raw == 'review';
  }

  static bool _isListingStatus(String? value) {
    final raw = (value ?? '').toLowerCase().trim();
    if (raw.isEmpty) return true;
    return raw == 'new' ||
        raw == 'open' ||
        raw == 'applied' ||
        raw == 'active' ||
        raw == 'pending';
  }

  Map<String, dynamic> get displayData {
    final data = _buildDisplayData(raw);
    return contactHidden ? CandidateAvailability.stripContact(data) : data;
  }

  static Map<String, dynamic>? resumeFromData(Map<String, dynamic> data) {
    final raw = data['resume'] ??
        data['resume_url'] ??
        data['resume_path'] ??
        data['cv_url'];
    if (raw == null) return null;
    if (raw is Map<String, dynamic>) return raw;
    if (raw is Map) return Map<String, dynamic>.from(raw);
    if (raw is String && raw.trim().isNotEmpty) {
      final url = raw.trim();
      final segments = url.split('/').where((s) => s.isNotEmpty).toList();
      final last = segments.isNotEmpty ? segments.last.split('?').first : '';
      return {
        'file_url': url,
        'file_name': last.toLowerCase().endsWith('.pdf') ? last : 'Resume.pdf',
      };
    }
    return null;
  }

  static Map<String, dynamic> _buildDisplayData(Map<String, dynamic> json) {
    final data = Map<String, dynamic>.from(json);

    for (final key in [
      'requirement',
      'user_requirement',
      'user',
      'user_profile',
      'profile',
      'candidate',
      'applicant',
      'employer_action',
      'actions',
    ]) {
      final block = json[key];
      if (block is Map<String, dynamic>) {
        for (final entry in block.entries) {
          // Never let nested user/profile `id` overwrite the requirement id.
          if (entry.key == 'id') continue;
          data.putIfAbsent(entry.key, () => entry.value);
        }
        data[key] = block;
      } else if (block is Map) {
        final map = Map<String, dynamic>.from(block);
        for (final entry in map.entries) {
          if (entry.key == 'id') continue;
          data.putIfAbsent(entry.key, () => entry.value);
        }
        data[key] = map;
      }
    }

    return data;
  }

  /// Prefer top-level list/detail `id` for status APIs (hire/shortlist).
  /// Nested `user_requirement.id` / `user.id` caused 404 after shortlist→hire.
  static String resolveActionId(Map<String, dynamic> json) {
    final candidates = <dynamic>[
      // Explicit action ids on the payload root.
      json['user_job_requirement_id'],
      json['employer_user_requirement_id'],
      // List/detail primary id — this is what shortlist succeeds with.
      json['id'],
      json['requirement_id'],
      json['user_requirement_id'],
      if (json['user_job_requirement'] is Map)
        (json['user_job_requirement'] as Map)['id'],
      if (json['pivot'] is Map) (json['pivot'] as Map)['id'],
      json['pivot_id'],
    ];
    for (final c in candidates) {
      final s = c?.toString().trim() ?? '';
      if (s.isNotEmpty && s != 'null' && s != '0') return s;
    }
    return '';
  }

  static Map<String, dynamic> _mergePayload(Map<String, dynamic> json) {
    return _buildDisplayData(json);
  }

  List<MapEntry<String, String>> get additionalDisplayFields {
    const skipKeys = {
      'id',
      'requirement_id',
      'user',
      'requirement',
      'user_requirement',
      'actions',
      'pagination',
      'success',
      'message',
      'data',
      'meta',
    };
    const knownKeys = {
      'user_name',
      'full_name',
      'name',
      'category',
      'category_name',
      'job_details',
      'description',
      'details',
      'requirement',
      'phone',
      'mobile',
      'email',
      'status',
      'status_label',
      'created_at',
      'request_date',
      'city',
      'state',
      'profile_photo',
      'rejection_reason',
      'experience',
      'experience_label',
      'qualification',
      'course_name',
      'bio',
      'about',
      'application_message',
      'message',
      'address',
      'location',
      'location_display',
      'skill_tags',
      'skills',
      'categories',
      'preferences',
      'job_preferences',
      'user_preferences',
      'work_experience',
      'qualifications',
      'resume',
      'applied_at',
      'applied_at_display',
      'category_id',
      'job_category',
      'job_category_id',
      'city_id',
      'state_id',
      'locality_type',
      'locality_id',
      'locality_name',
      'locality',
      'user_id',
      'employer_id',
      'cat_id',
      'sub_cat_id',
      'mobile_display',
      'is_available',
      'availability_status',
      'availability_label',
      'availability_tag',
      'contact_hidden',
      'availability_updated_at',
      'is_premium',
      'premium_badge',
    };

    final rows = <MapEntry<String, String>>[];
    void addRow(String key, dynamic value) {
      final text = _displayValue(value, key: key);
      if (text == null) return;
      rows.add(MapEntry(_labelFromKey(key), text));
    }

    for (final entry in raw.entries) {
      final key = entry.key;
      if (skipKeys.contains(key) ||
          knownKeys.contains(key) ||
          _isHiddenAdditionalField(key)) {
        continue;
      }
      if (entry.value is Map || entry.value is List) continue;
      addRow(key, entry.value);
    }
    return rows;
  }

  static bool _isHiddenAdditionalField(String key) {
    final normalized = key.toLowerCase().trim();
    if (normalized.endsWith('_id') || normalized == 'id') return true;
    const hidden = {
      'job_category',
      'job_category_id',
      'category_id',
      'city_id',
      'state_id',
      'locality',
      'locality_type',
      'locality_id',
      'locality_name',
      'localitytype',
      'localityid',
      'localityname',
    };
    return hidden.contains(normalized);
  }

  static String? _pick(String? current, String? incoming) {
    if (incoming != null && incoming.trim().isNotEmpty) return incoming.trim();
    return current;
  }

  static bool _looksLikeDateField(String key) {
    final k = key.toLowerCase().trim();
    return k.contains('date') ||
        k.endsWith('_at') ||
        k == 'dob' ||
        k == 'updated' ||
        k == 'created' ||
        k.contains('birth');
  }

  static String? _displayValue(dynamic value, {String? key}) {
    if (value == null) return null;
    if (value is bool) return value ? TKeys.yes.tr : TKeys.no.tr;
    if (value is DateTime) {
      final withTime = key == null || !_looksLikeDateOnlyField(key);
      return Helpers.formatDisplayDateValue(
        value.toIso8601String(),
        withTime: withTime,
      );
    }
    final text = value.toString().trim();
    if (text.isEmpty) return null;
    if (key != null && _looksLikeDateField(key)) {
      return Helpers.formatDisplayDateValue(
        text,
        withTime: !_looksLikeDateOnlyField(key),
      );
    }
    // Raw ISO timestamps even without a date-like key.
    if (RegExp(r'^\d{4}-\d{2}-\d{2}').hasMatch(text)) {
      return Helpers.formatDisplayDateValue(text);
    }
    return text;
  }

  static bool _looksLikeDateOnlyField(String key) {
    final k = key.toLowerCase().trim();
    return k == 'date_of_birth' ||
        k == 'dob' ||
        k == 'birth_date' ||
        (k.contains('birth') && !k.endsWith('_at'));
  }

  static String _labelFromKey(String key) {
    return Helpers.fieldLabel(key);
  }

  UserRequirementModel copyWith({
    String? status,
    String? statusLabel,
    String? rejectionReason,
    bool? canShortlist,
    bool? canReject,
    bool? canHire,
  }) {
    final nextStatus = status ?? this.status;
    final nextLabel = statusLabel ?? this.statusLabel;
    // Keep Home / Available Candidates lists in sync after shortlist/hire/reject:
    // API often keeps listing status "active", so stamp employer_action in raw.
    final nextRaw = Map<String, dynamic>.from(raw);
    if (status != null) {
      nextRaw['status'] = status;
      nextRaw['application_status'] = status;
      nextRaw['status_tab'] = status;
      nextRaw['is_shortlisted'] = status == 'shortlisted';
      final prevAction = nextRaw['employer_action'];
      final action = prevAction is Map
          ? Map<String, dynamic>.from(prevAction)
          : <String, dynamic>{};
      action['status'] = status;
      nextRaw['employer_action'] = action;
    }
    if (statusLabel != null) {
      nextRaw['status_label'] = statusLabel;
    }
    return UserRequirementModel(
      id: id,
      userName: userName,
      category: category,
      categoryId: categoryId,
      jobDetails: jobDetails,
      contactPhone: contactPhone,
      contactEmail: contactEmail,
      status: nextStatus,
      statusLabel: nextLabel,
      requestDateDisplay: requestDateDisplay,
      cityName: cityName,
      stateName: stateName,
      cityId: cityId,
      createdAt: createdAt,
      profilePhoto: profilePhoto,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      canShortlist: canShortlist ?? this.canShortlist,
      canReject: canReject ?? this.canReject,
      canHire: canHire ?? this.canHire,
      experienceLabel: experienceLabel ?? this.experienceLabel,
      qualification: qualification ?? this.qualification,
      bio: bio ?? this.bio,
      applicationMessage: applicationMessage ?? this.applicationMessage,
      address: address ?? this.address,
      locationLabel: locationLabel ?? this.locationLabel,
      skills: skills ?? this.skills,
      categories: categories ?? this.categories,
      preferences: preferences ?? this.preferences,
      contactHidden: contactHidden,
      availabilityTag: availabilityTag,
      isPremium: isPremium,
      premiumBadge: premiumBadge,
      raw: nextRaw,
    );
  }

  static UserRequirementModel fromDetailJson(Map<String, dynamic> json) {
    final merged = _mergePayload(json);
    return UserRequirementModel.fromJson(merged);
  }

  factory UserRequirementModel.fromJson(Map<String, dynamic> json) {
    final merged = CandidateAvailability.stripContact(_mergePayload(json));
    final contactHidden = CandidateAvailability.isContactHidden(merged);
    final stateRaw = merged['state'];
    final cityRaw = merged['city'];
    final stateName = stateRaw is Map
        ? stateRaw['name'] as String?
        : stateRaw as String?;
    final cityName = cityRaw is Map
        ? cityRaw['name'] as String?
        : cityRaw as String? ??
            merged['city_name'] as String?;

    final categoryRaw = merged['category'];
    final categoryName = categoryRaw is Map
        ? categoryRaw['name'] as String?
        : categoryRaw as String? ??
            merged['category_name'] as String?;

    final actions = merged['actions'] as Map<String, dynamic>? ?? {};
    final user = merged['user'] is Map<String, dynamic>
        ? merged['user'] as Map<String, dynamic>
        : null;
    final resolvedId = resolveActionId(json);

    return UserRequirementModel(
      id: resolvedId.isNotEmpty
          ? resolvedId
          : (merged['id'] ?? merged['requirement_id'])?.toString() ?? '',
      userName: merged['user_name'] as String? ??
          user?['name'] as String? ??
          user?['full_name'] as String? ??
          merged['full_name'] as String? ??
          merged['name'] as String?,
      category: categoryName ??
          (merged['category'] is String ? merged['category'] as String? : null),
      categoryId: _toInt(merged['category_id']) ??
          (categoryRaw is Map ? _toInt(categoryRaw['id']) : null),
      jobDetails: merged['job_details'] as String? ??
          merged['description'] as String? ??
          merged['details'] as String? ??
          (merged['requirement'] is String
              ? merged['requirement'] as String?
              : null) ??
          merged['requirement_text'] as String?,
      contactPhone: merged['phone'] as String? ??
          user?['phone'] as String? ??
          user?['mobile'] as String? ??
          merged['mobile'] as String? ??
          merged['contact_phone'] as String? ??
          merged['contact_number'] as String? ??
          merged['mobile_display'] as String?,
      contactEmail: merged['email'] as String? ??
          user?['email'] as String? ??
          merged['contact_email'] as String?,
      status: _parseStatus(merged, merged),
      statusLabel: _parseStatusLabel(merged),
      requestDateDisplay: merged['request_date_display'] as String? ??
          merged['applied_at_display'] as String? ??
          merged['created_at_display'] as String? ??
          merged['display_date'] as String?,
      cityName: cityName,
      stateName: stateName,
      cityId: _toInt(merged['city_id']) ??
          (cityRaw is Map ? _toInt(cityRaw['id']) : null),
      createdAt: _parseDate(
        merged['created_at'] ?? merged['request_date'] ?? merged['applied_at'],
      ),
      profilePhoto: merged['profile_photo'] as String? ??
          user?['profile_photo'] as String? ??
          user?['photo'] as String?,
      rejectionReason: merged['rejection_reason'] as String? ??
          merged['reject_reason'] as String?,
      canShortlist: merged['can_shortlist'] as bool? ??
          actions['can_shortlist'] as bool? ??
          false,
      canReject: merged['can_reject'] as bool? ??
          actions['can_reject'] as bool? ??
          false,
      canHire:
          merged['can_hire'] as bool? ?? actions['can_hire'] as bool? ?? false,
      experienceLabel: merged['experience_label'] as String? ??
          merged['experience'] as String? ??
          merged['total_experience'] as String? ??
          merged['years_of_experience']?.toString(),
      qualification: merged['qualification'] as String? ??
          merged['course_name'] as String? ??
          merged['education'] as String?,
      bio: merged['bio'] as String? ?? merged['about'] as String?,
      applicationMessage: merged['application_message'] as String? ??
          merged['message'] as String?,
      address: merged['address'] as String?,
      locationLabel: merged['location'] as String? ??
          merged['location_display'] as String?,
      skills: _parseStringList(
        merged['skill_tags'] ?? merged['skills'] ?? merged['required_skills'],
      ),
      categories: _parseStringList(merged['categories']),
      preferences: _parsePreferences(merged),
      contactHidden: contactHidden,
      availabilityTag: CandidateAvailability.tag(merged),
      isPremium: CandidatePremium.isPremium(merged),
      premiumBadge: CandidatePremium.badge(merged),
      raw: merged,
    );
  }

  static List<String> _parseStringList(dynamic value) {
    if (value is List) {
      return value
          .map((e) {
            if (e is Map) {
              return (e['name'] ?? e['title'] ?? e['label'])?.toString();
            }
            return e.toString();
          })
          .whereType<String>()
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }
    if (value is String && value.trim().isNotEmpty) {
      return value
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }
    return const [];
  }

  static List<String> _parsePreferences(Map<String, dynamic> json) {
    final values = <String>[];
    final rawPrefs = json['preferences'] ??
        json['job_preferences'] ??
        json['user_preferences'] ??
        json['preference'];

    if (rawPrefs is List) {
      for (final item in rawPrefs) {
        if (item is Map) {
          final label = item['label'] ?? item['name'] ?? item['title'];
          final val = item['value'] ?? item['preference'];
          if (label != null && val != null) {
            values.add('$label: $val');
          } else {
            final text = _displayValue(item['name'] ?? item['title'] ?? item);
            if (text != null) values.add(text);
          }
        } else {
          final text = _displayValue(item);
          if (text != null) values.add(text);
        }
      }
    } else if (rawPrefs is Map) {
      rawPrefs.forEach((key, value) {
        final text = _displayValue(value);
        if (text != null) values.add('${_labelFromKey(key)}: $text');
      });
    } else {
      final text = _displayValue(rawPrefs);
      if (text != null) values.add(text);
    }

    return values;
  }

  String get displayDate {
    if (requestDateDisplay != null && requestDateDisplay!.trim().isNotEmpty) {
      return requestDateDisplay!;
    }
    if (createdAt != null) {
      return Helpers.formatDate(createdAt);
    }
    return '';
  }

  String get categoryLabel =>
      (category ?? '').trim().isNotEmpty ? category!.trim() : '';

  String get resolvedStatusLabel {
    final code = (status ?? '').trim();
    if (code.isNotEmpty) return Helpers.statusLabel(code);
    final label = (statusLabel ?? '').trim();
    if (label.isNotEmpty) return Helpers.statusLabel(label);
    return '';
  }

  String get locationDisplay {
    final parts = <String>[
      if (cityName != null && cityName!.trim().isNotEmpty) cityName!.trim(),
      if (stateName != null && stateName!.trim().isNotEmpty) stateName!.trim(),
    ];
    return parts.join(', ');
  }

  String get contactDisplay {
    final parts = <String>[
      if (contactPhone != null && contactPhone!.trim().isNotEmpty)
        contactPhone!.trim(),
      if (contactEmail != null && contactEmail!.trim().isNotEmpty)
        contactEmail!.trim(),
    ];
    return parts.join(' • ');
  }

  static String? _parseStatus(
    Map<String, dynamic> json,
    Map<String, dynamic> source,
  ) {
    // Prefer employer_action (API: status stays "active", action is shortlisted/hired).
    final employerAction = json['employer_action'] ?? source['employer_action'];
    if (employerAction is Map) {
      final actionStatus = employerAction['status']?.toString().trim() ?? '';
      if (actionStatus.isNotEmpty) {
        final lower = actionStatus.toLowerCase();
        if (lower.contains('hire')) return 'hired';
        if (lower.contains('reject')) return 'rejected';
        if (lower.contains('shortlist')) return 'shortlisted';
      }
    }

    for (final flag in [
      json['is_shortlisted'],
      source['is_shortlisted'],
      json['shortlisted'],
      source['shortlisted'],
    ]) {
      if (flag == true || flag == 1 || flag?.toString() == '1') {
        return 'shortlisted';
      }
    }

    // Prefer employer action status over requirement listing status ("active").
    final candidates = <dynamic>[
      if (employerAction is Map) employerAction['status'],
      json['employer_status'],
      json['hire_status'],
      json['application_status'],
      json['status_tab'],
      json['action_status'],
      if (json['actions'] is Map) (json['actions'] as Map)['status'],
      if (json['pivot'] is Map) (json['pivot'] as Map)['status'],
      source['employer_status'],
      source['hire_status'],
      source['application_status'],
      source['status_tab'],
      json['status'],
      json['requirement_status'],
      source['status'],
      source['requirement_status'],
      json['status_label'],
      json['status_display'],
    ];

    String? fallback;
    for (final raw in candidates) {
      final s = raw?.toString().trim() ?? '';
      if (s.isEmpty || s.toLowerCase() == 'null') continue;
      final lower = s.toLowerCase();
      if (lower.contains('hire')) return 'hired';
      if (lower.contains('reject')) return 'rejected';
      if (lower.contains('shortlist')) return 'shortlisted';
      // Skip listing-only statuses until we know there's no action status.
      if (lower == 'active' ||
          lower == 'open' ||
          lower == 'new' ||
          lower == 'pending' ||
          lower == 'applied') {
        fallback ??= s;
        continue;
      }
      fallback ??= s;
    }

    if (_hasHireMarker(json) || _hasHireMarker(source)) return 'hired';
    return fallback;
  }

  static String? _parseStatusLabel(Map<String, dynamic> json) {
    final status = _parseStatus(json, json);
    if (status == 'hired') {
      return json['status_label']?.toString().toLowerCase().contains('hire') ==
              true
          ? json['status_label']?.toString()
          : 'Hired';
    }
    return json['status_label'] as String? ??
        json['status_display'] as String?;
  }

  static int? _toInt(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    if (v is double) return v.toInt();
    return int.tryParse(v.toString());
  }

  static DateTime? _parseDate(dynamic v) {
    if (v == null) return null;
    if (v is DateTime) return v;
    return DateTime.tryParse(v.toString());
  }
}
