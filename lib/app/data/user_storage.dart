import 'package:get_storage/get_storage.dart';

import 'premium_models.dart';

/// Singleton that persists and reads all logged-in user data.
/// Call [saveUser] after any successful login or registration.
class UserStorage {
  static final UserStorage _instance = UserStorage._internal();
  factory UserStorage() => _instance;
  UserStorage._internal();

  final _box = GetStorage();

  // ── Storage keys ────────────────────────────────────────────────────────────
  static const _kToken       = 'auth_token';
  static const _kTokenType   = 'token_type';
  static const _kLoggedIn    = 'is_logged_in';
  static const _kUserId      = 'user_id';
  static const _kName        = 'user_name';
  static const _kMobile      = 'user_mobile';
  static const _kUserType    = 'user_type';
  static const _kExperienceLevel = 'experience_level';
  static const _kGender      = 'user_gender';
  static const _kDob         = 'user_dob';
  static const _kPhoto       = 'profile_photo';
  static const _kEmail       = 'user_email';
  static const _kCityId      = 'city_id';
  static const _kCityName    = 'city_name';
  static const _kLocalityId  = 'locality_id';
  static const _kLocalityName = 'locality_name';
  static const _kLocalityType = 'locality_type';
  static const _kAddress     = 'current_address';
  static const _kNewJobNotificationsEnabled = 'new_job_notifications_enabled';
  static const _kIsAvailable = 'is_available';
  static const _kSubscription = 'user_subscription';
  /// Survives logout — signup city/tehsil when login API omits them.
  static const _kPendingLocation = 'pending_user_location';

  // ── Save ────────────────────────────────────────────────────────────────────

  /// Pass the [data] map from the API response (the value of `response['data']`).
  /// Works for both login and registration responses.
  void saveUser(Map<dynamic, dynamic> data) {
    final normalized = _normalizeProfilePayload(data);
    final token = normalized['token']?.toString() ?? '';
    final tokenType = normalized['token_type']?.toString() ?? 'Bearer';
    if (token.isNotEmpty) {
      _box.write(_kToken, token);
      _box.write(_kTokenType, tokenType);
      _box.write(_kLoggedIn, true);
    }
    final user = normalized['user'] is Map ? normalized['user'] as Map : {};
    _writeUser(user);
    // Profile/login sometimes put city/tehsil on `data`, not nested `user`.
    _mergeLocationFrom(normalized);
    _mergeLocationFrom(user);
  }

  Map<String, dynamic> _normalizeProfilePayload(Map<dynamic, dynamic> data) {
    final out = Map<String, dynamic>.from(data);
    final user = out['user'] is Map
        ? Map<String, dynamic>.from(out['user'] as Map)
        : <String, dynamic>{};

    for (final key in [
      'city_id',
      'city',
      'locality_id',
      'tehsil_id',
      'tahsil_id',
      'village_id',
      'locality',
      'tehsil',
      'tahsil',
      'village',
      'locality_type',
      'locality_name',
      'tehsil_name',
      'tahsil_name',
    ]) {
      if (!_hasScalarOrLocation(user[key]) && _hasScalarOrLocation(out[key])) {
        user[key] = out[key];
      }
    }

    final localityId = _readPositiveInt(user['locality_id']) ??
        _readPositiveInt(user['tehsil_id']) ??
        _readPositiveInt(user['tahsil_id']) ??
        _readPositiveInt(user['village_id']) ??
        _readPositiveInt(_asMap(user['locality'])?['id']) ??
        _readPositiveInt(_asMap(user['tehsil'])?['id']) ??
        _readPositiveInt(_asMap(user['tahsil'])?['id']) ??
        _readPositiveInt(_asMap(user['village'])?['id']);
    if (localityId != null) {
      user['locality_id'] = localityId;
      user['tehsil_id'] ??= localityId;
    }

    if (!_hasScalarOrLocation(user['locality'])) {
      if (_hasScalarOrLocation(user['tehsil'])) {
        user['locality'] = user['tehsil'];
      } else if (_hasScalarOrLocation(user['tahsil'])) {
        user['locality'] = user['tahsil'];
      } else if (_hasScalarOrLocation(user['village'])) {
        user['locality'] = user['village'];
      }
    }
    if (_hasScalarOrLocation(user['locality']) &&
        !_hasScalarOrLocation(user['tehsil'])) {
      user['tehsil'] = user['locality'];
    }

    if (user.isNotEmpty) {
      out['user'] = user;
    }
    return out;
  }

  bool _hasScalarOrLocation(dynamic value) {
    if (value == null) return false;
    if (value is Map) {
      final map = _asMap(value);
      if (map == null) return false;
      final id = _readPositiveInt(map['id']) ??
          _readPositiveInt(map['locality_id']) ??
          _readPositiveInt(map['tehsil_id']);
      final name = map['name']?.toString().trim() ??
          map['label']?.toString().trim() ??
          '';
      return id != null || name.isNotEmpty;
    }
    final text = value.toString().trim();
    return text.isNotEmpty && text.toLowerCase() != 'null';
  }

  void _writeUser(Map user) {
    _writeIfNotEmpty(_kUserId, user['id']?.toString());
    _writeIfNotEmpty(_kName, user['full_name']?.toString());
    _writeIfNotEmpty(_kMobile, user['mobile']?.toString());
    _writeIfNotEmpty(_kUserType, user['user_type']?.toString());
    final expLevel = user['experience_level']?.toString().trim().toLowerCase();
    if (expLevel != null && expLevel.isNotEmpty) {
      _box.write(_kExperienceLevel, expLevel);
    }
    _writeIfNotEmpty(_kGender, user['gender']?.toString());
    _writeIfNotEmpty(_kDob, user['dob']?.toString());
    // Don't wipe photo when API omits / returns empty after multipart update.
    final photo = user['profile_photo']?.toString().trim();
    if (photo != null && photo.isNotEmpty) {
      _box.write(_kPhoto, photo);
    }
    _writeIfNotEmpty(_kEmail, user['email']?.toString());
    _mergeLocationFrom(user);

    // Don't wipe address when API omits / returns empty.
    final address = user['current_address']?.toString().trim();
    if (address != null && address.isNotEmpty) {
      _box.write(_kAddress, address);
    } else if (user.containsKey('current_address') && this.address.isEmpty) {
      _box.write(_kAddress, '');
    }

    if (user.containsKey('new_job_notifications_enabled')) {
      _box.write(
        _kNewJobNotificationsEnabled,
        _readBool(user['new_job_notifications_enabled'], defaultValue: true),
      );
    }

    if (user.containsKey('is_available')) {
      _box.write(
        _kIsAvailable,
        _readBool(user['is_available'], defaultValue: true),
      );
    }

    if (user.containsKey('subscription')) {
      updateSubscription(user['subscription']);
    }
  }

  bool _readBool(dynamic value, {required bool defaultValue}) {
    if (value == null) return defaultValue;
    if (value is bool) return value;
    final text = value.toString().trim().toLowerCase();
    if (text == 'true' || text == '1') return true;
    if (text == 'false' || text == '0') return false;
    return defaultValue;
  }

  void _writeIfNotEmpty(String key, String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty || text.toLowerCase() == 'null') return;
    _box.write(key, text);
  }

  int? _readPositiveInt(dynamic value) {
    if (value == null) return null;
    final parsed = int.tryParse(value.toString());
    if (parsed == null || parsed <= 0) return null;
    return parsed;
  }

  Map<String, dynamic>? _asMap(dynamic value) {
    if (value is Map) return Map<String, dynamic>.from(value);
    return null;
  }

  void _mergeLocationFrom(Map source) {
    final cityId = _readPositiveInt(source['city_id']) ??
        _readPositiveInt(_asMap(source['city'])?['id']);
    if (cityId != null) {
      _box.write(_kCityId, cityId.toString());
    }
    final cityName = _asMap(source['city'])?['name']?.toString().trim() ??
        source['city_name']?.toString().trim();
    if (cityName != null &&
        cityName.isNotEmpty &&
        cityName.toLowerCase() != 'null') {
      _box.write(_kCityName, cityName);
    }

    final localityId = _readLocalityId(source);
    if (localityId != null) {
      _box.write(_kLocalityId, localityId.toString());
    }
    final localityName = _readLocalityName(source);
    if (localityName != null && localityName.isNotEmpty) {
      _box.write(_kLocalityName, localityName);
    }
    final localityType = _readLocalityType(source);
    if (localityType != null && localityType.isNotEmpty) {
      _box.write(_kLocalityType, localityType);
    }
  }

  int? _readLocalityId(Map user) {
    return _readPositiveInt(user['locality_id']) ??
        _readPositiveInt(user['tehsil_id']) ??
        _readPositiveInt(user['tahsil_id']) ??
        _readPositiveInt(user['village_id']) ??
        _readPositiveInt(_asMap(user['locality'])?['id']) ??
        _readPositiveInt(_asMap(user['locality'])?['locality_id']) ??
        _readPositiveInt(_asMap(user['locality'])?['tehsil_id']) ??
        _readPositiveInt(_asMap(user['tehsil'])?['id']) ??
        _readPositiveInt(_asMap(user['tahsil'])?['id']) ??
        _readPositiveInt(_asMap(user['village'])?['id']);
  }

  String? _readLocalityName(Map user) {
    for (final key in ['locality', 'tehsil', 'tahsil', 'village']) {
      final nested = _asMap(user[key]);
      if (nested == null) continue;
      final label = nested['label']?.toString().trim();
      if (label != null &&
          label.isNotEmpty &&
          label.toLowerCase() != 'null') {
        return label;
      }
      final name = nested['name']?.toString().trim();
      if (name != null && name.isNotEmpty && name.toLowerCase() != 'null') {
        return name;
      }
    }
    for (final key in [
      'locality_name',
      'tehsil_name',
      'tahsil_name',
      'village_name',
      'tehsil',
      'tahsil',
      'locality',
    ]) {
      final flat = user[key];
      if (flat is Map) continue;
      final text = flat?.toString().trim();
      if (text != null &&
          text.isNotEmpty &&
          text.toLowerCase() != 'null' &&
          int.tryParse(text) == null) {
        return text;
      }
    }
    return null;
  }

  String? _readLocalityType(Map user) {
    final direct = user['locality_type']?.toString().trim();
    if (direct != null && direct.isNotEmpty && direct.toLowerCase() != 'null') {
      return direct;
    }
    for (final key in ['locality', 'tehsil', 'tahsil', 'village']) {
      final nested = _asMap(user[key]);
      final type = nested?['type']?.toString().trim();
      if (type != null && type.isNotEmpty) return type;
    }
    return null;
  }

  /// Reads tehsil/locality id from a profile/login payload before persisting it.
  int? extractLocalityIdFromPayload(Map<dynamic, dynamic> data) {
    final normalized = _normalizeProfilePayload(data);
    final user = normalized['user'] is Map
        ? normalized['user'] as Map
        : normalized;
    return _readLocalityId(user) ?? _readLocalityId(normalized);
  }

  /// Keeps location when API response omits fields (e.g. register/profile).
  void patchLocationIfMissing({
    int? cityId,
    String? cityName,
    int? localityId,
    String? localityName,
    String? localityType,
  }) {
    if (this.cityId <= 0 && cityId != null && cityId > 0) {
      _box.write(_kCityId, cityId.toString());
    }
    if (this.cityName.isEmpty && cityName != null && cityName.isNotEmpty) {
      _box.write(_kCityName, cityName);
    }
    if (this.localityId <= 0 && localityId != null && localityId > 0) {
      _box.write(_kLocalityId, localityId.toString());
    }
    if (this.localityName.isEmpty &&
        localityName != null &&
        localityName.isNotEmpty) {
      _box.write(_kLocalityName, localityName);
    }
    if (this.localityType.isEmpty &&
        localityType != null &&
        localityType.trim().isNotEmpty) {
      _box.write(_kLocalityType, localityType.trim());
    }
  }

  /// Force-write location from signup / known form values.
  void setLocation({
    int? cityId,
    String? cityName,
    int? localityId,
    String? localityName,
    String? localityType,
  }) {
    if (cityId != null && cityId > 0) {
      _box.write(_kCityId, cityId.toString());
    }
    if (cityName != null && cityName.trim().isNotEmpty) {
      _box.write(_kCityName, cityName.trim());
    }
    if (localityId != null && localityId > 0) {
      _box.write(_kLocalityId, localityId.toString());
    }
    if (localityName != null && localityName.trim().isNotEmpty) {
      _box.write(_kLocalityName, localityName.trim());
    }
    if (localityType != null && localityType.trim().isNotEmpty) {
      _box.write(_kLocalityType, localityType.trim());
    }
  }

  // ── Read ────────────────────────────────────────────────────────────────────

  String get token      => _box.read(_kToken)     ?? '';
  String get tokenType  => _box.read(_kTokenType) ?? 'Bearer';
  bool   get isLoggedIn => _box.read(_kLoggedIn)  ?? false;
  String get userId     => _box.read(_kUserId)    ?? '';
  String get fullName   => _box.read(_kName)      ?? '';
  String get mobile     => _box.read(_kMobile)    ?? '';
  String get userType   => _box.read(_kUserType)  ?? '';
  String get experienceLevel => _box.read(_kExperienceLevel) ?? '';
  bool get isFresher => experienceLevel.toLowerCase() == 'fresher';
  bool get isExperienced => experienceLevel.toLowerCase() == 'experienced';
  String get gender     => _box.read(_kGender)    ?? '';
  String get dob        => _box.read(_kDob)       ?? '';
  String get profilePhoto => _box.read(_kPhoto)   ?? '';
  String get email      => _box.read(_kEmail)     ?? '';
  int    get cityId     => int.tryParse(_box.read(_kCityId)?.toString()   ?? '') ?? 0;
  String get cityName   => _box.read(_kCityName)  ?? '';
  int    get localityId =>
      int.tryParse(_box.read(_kLocalityId)?.toString() ?? '') ?? 0;
  String get localityName => _box.read(_kLocalityName) ?? '';
  String get localityType {
    final type = (_box.read(_kLocalityType) ?? '').toString().trim();
    if (type.isNotEmpty) return type;
    return localityId > 0 ? 'tehsil' : '';
  }
  String get address    => _box.read(_kAddress)   ?? '';
  bool get newJobNotificationsEnabled =>
      _readBool(_box.read(_kNewJobNotificationsEnabled), defaultValue: true);
  bool get isAvailable =>
      _readBool(_box.read(_kIsAvailable), defaultValue: true);

  UserSubscriptionSummary get subscription {
    final raw = _box.read(_kSubscription);
    if (raw is Map) {
      return UserSubscriptionSummary.fromJson(Map<String, dynamic>.from(raw));
    }
    return UserSubscriptionSummary.empty;
  }

  bool get isPremium => subscription.isPremium;
  String? get premiumBadge => subscription.premiumBadge;

  bool get hasCompleteLocation =>
      cityId > 0 && (localityId > 0 || localityName.trim().isNotEmpty);

  static String _normalizeMobile(String? value) {
    return (value ?? '').replaceAll(RegExp(r'\D'), '');
  }

  /// Stash city/tehsil from signup or profile edit (kept across logout).
  void savePendingLocation({
    String? mobile,
    int? cityId,
    String? cityName,
    int? localityId,
    String? localityName,
    String? localityType,
  }) {
    if (cityId == null || cityId <= 0) return;
    if ((localityId == null || localityId <= 0) &&
        (localityName == null || localityName.trim().isEmpty)) {
      return;
    }
    _box.write(_kPendingLocation, {
      'mobile': _normalizeMobile(mobile ?? this.mobile),
      'city_id': cityId,
      'city_name': cityName?.trim() ?? '',
      'locality_id': localityId ?? 0,
      'locality_name': localityName?.trim() ?? '',
      'locality_type': localityType?.trim() ?? 'tehsil',
    });
  }

  Map<String, dynamic>? getPendingLocation() {
    final raw = _box.read(_kPendingLocation);
    if (raw is Map) return Map<String, dynamic>.from(raw);
    return null;
  }

  /// Fill gaps from pending signup/edit location (matched by mobile).
  void applyPendingLocationIfMissing({String? mobile}) {
    final pending = getPendingLocation();
    if (pending == null) return;

    final pendingMobile = _normalizeMobile(pending['mobile']?.toString());
    final currentMobile = _normalizeMobile(mobile ?? this.mobile);
    if (pendingMobile.isNotEmpty &&
        currentMobile.isNotEmpty &&
        pendingMobile != currentMobile) {
      return;
    }

    patchLocationIfMissing(
      cityId: _readPositiveInt(pending['city_id']),
      cityName: pending['city_name']?.toString(),
      localityId: _readPositiveInt(pending['locality_id']),
      localityName: pending['locality_name']?.toString(),
      localityType: pending['locality_type']?.toString(),
    );
  }

  void clearPendingLocation() => _box.remove(_kPendingLocation);

  /// Updates only [user_type] without touching other profile fields.
  void updateUserType(String type) {
    final value = type.trim().toLowerCase();
    if (value.isNotEmpty) {
      _box.write(_kUserType, value);
    }
  }

  /// Updates only NEW_JOB_POSTED alert preference (default ON for existing users).
  void updateNewJobNotificationsEnabled(bool enabled) {
    _box.write(_kNewJobNotificationsEnabled, enabled);
  }

  /// Updates only the availability toggle (default ON).
  void updateIsAvailable(bool available) {
    _box.write(_kIsAvailable, available);
  }

  /// Stores `user.subscription` (null clears it).
  void updateSubscription(dynamic subscription) {
    if (subscription is Map) {
      _box.write(_kSubscription, Map<String, dynamic>.from(subscription));
    } else {
      _box.remove(_kSubscription);
    }
  }

  /// Updates only [experience_level] (`fresher` | `experienced`).
  void updateExperienceLevel(String level) {
    final value = level.trim().toLowerCase();
    if (value.isEmpty) {
      _box.remove(_kExperienceLevel);
      return;
    }
    _box.write(_kExperienceLevel, value);
  }

  /// Keep a local/server photo URL so completion checks don't fail after upload
  /// when the API omits `profile_photo` in the response.
  void ensureProfilePhoto(String urlOrPath) {
    final value = urlOrPath.trim();
    if (value.isEmpty) return;
    if (profilePhoto.trim().isEmpty) {
      _box.write(_kPhoto, value);
    }
  }

  // ── Display helpers ─────────────────────────────────────────────────────────

  /// Full name or 'User' fallback
  String get displayName => fullName.isNotEmpty ? fullName : 'User';

  /// Always returns +91 XXXXXXXXXX format
  String get displayMobile {
    final m = mobile;
    if (m.isEmpty) return '';
    if (m.startsWith('+91')) return m;
    if (m.startsWith('91') && m.length >= 12) return '+91 ${m.substring(2)}';
    return '+91 $m';
  }

  /// 10-digit number only (for text fields)
  String get mobileDigits {
    final m = mobile;
    if (m.startsWith('+91')) return m.replaceFirst('+91', '').trim();
    if (m.startsWith('91') && m.length >= 12) return m.substring(2);
    return m;
  }

  /// Converts yyyy-MM-dd → dd/MM/yyyy for display
  String get displayDob {
    final d = dob;
    if (d.isEmpty) return '';
    try {
      final parts = d.split('-');
      if (parts.length == 3) return '${parts[2]}/${parts[1]}/${parts[0]}';
    } catch (_) {}
    return d;
  }

  /// Capitalises gender (male → Male)
  String get displayGender {
    final g = gender;
    if (g.isEmpty) return 'Male';
    return g[0].toUpperCase() + g.substring(1);
  }

  // ── Clear ────────────────────────────────────────────────────────────────────

  void clear() {
    _box.remove(_kToken);
    _box.remove(_kTokenType);
    _box.remove(_kLoggedIn);
    _box.remove(_kUserId);
    _box.remove(_kName);
    _box.remove(_kMobile);
    _box.remove(_kUserType);
    _box.remove(_kExperienceLevel);
    _box.remove(_kGender);
    _box.remove(_kDob);
    _box.remove(_kPhoto);
    _box.remove(_kEmail);
    _box.remove(_kCityId);
    _box.remove(_kCityName);
    _box.remove(_kLocalityId);
    _box.remove(_kLocalityName);
    _box.remove(_kLocalityType);
    _box.remove(_kAddress);
    _box.remove(_kNewJobNotificationsEnabled);
    _box.remove(_kIsAvailable);
    _box.remove(_kSubscription);
  }
}
