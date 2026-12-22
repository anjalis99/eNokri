class UserModel {
  final String id;
  final String mobile;
  final String? name;
  final String? email;
  final String? address;
  final String? profilePhoto;
  final String? aadharPanPhoto;
  final bool isProfileComplete;
  final bool isCompanyRegistered;
  final bool isCompanyVerified;
  final String? companyId;
  final DateTime? createdAt;

  const UserModel({
    required this.id,
    required this.mobile,
    this.name,
    this.email,
    this.address,
    this.profilePhoto,
    this.aadharPanPhoto,
    this.isProfileComplete = false,
    this.isCompanyRegistered = false,
    this.isCompanyVerified = false,
    this.companyId,
    this.createdAt,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as String? ?? '',
      mobile: json['mobile'] as String? ?? '',
      name: json['name'] as String?,
      email: json['email'] as String?,
      address: json['address'] as String?,
      profilePhoto: json['profile_photo'] as String?,
      aadharPanPhoto: json['aadhar_pan_photo'] as String?,
      isProfileComplete: json['is_profile_complete'] as bool? ?? false,
      isCompanyRegistered: json['is_company_registered'] as bool? ?? false,
      isCompanyVerified: json['is_company_verified'] as bool? ?? false,
      companyId: json['company_id'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'mobile': mobile,
        'name': name,
        'email': email,
        'address': address,
        'profile_photo': profilePhoto,
        'aadhar_pan_photo': aadharPanPhoto,
        'is_profile_complete': isProfileComplete,
        'is_company_registered': isCompanyRegistered,
        'is_company_verified': isCompanyVerified,
        'company_id': companyId,
      };

  UserModel copyWith({
    String? name,
    String? email,
    String? address,
    String? profilePhoto,
    String? aadharPanPhoto,
    bool? isProfileComplete,
    bool? isCompanyRegistered,
    bool? isCompanyVerified,
    String? companyId,
  }) {
    return UserModel(
      id: id,
      mobile: mobile,
      name: name ?? this.name,
      email: email ?? this.email,
      address: address ?? this.address,
      profilePhoto: profilePhoto ?? this.profilePhoto,
      aadharPanPhoto: aadharPanPhoto ?? this.aadharPanPhoto,
      isProfileComplete: isProfileComplete ?? this.isProfileComplete,
      isCompanyRegistered: isCompanyRegistered ?? this.isCompanyRegistered,
      isCompanyVerified: isCompanyVerified ?? this.isCompanyVerified,
      companyId: companyId ?? this.companyId,
      createdAt: createdAt,
    );
  }
}
