class CompanyModel {
  final String id;
  final String employerId;
  final String name;
  final String? businessType;
  final String? address;
  final String? website;
  final String? description;
  final String? industryCategory;
  final String? companySize;
  final String? logoUrl;
  final String? photoUrl;
  final String? gstNumber;
  final String? panAadharDoc;
  final String? hrName;
  final String? hrEmail;
  final String? hrPhone;
  final bool isVerified;
  final String verificationStatus; // pending, approved, rejected
  final List<String> officeLocations;
  final DateTime? createdAt;

  const CompanyModel({
    required this.id,
    required this.employerId,
    required this.name,
    this.businessType,
    this.address,
    this.website,
    this.description,
    this.industryCategory,
    this.companySize,
    this.logoUrl,
    this.photoUrl,
    this.gstNumber,
    this.panAadharDoc,
    this.hrName,
    this.hrEmail,
    this.hrPhone,
    this.isVerified = false,
    this.verificationStatus = 'pending',
    this.officeLocations = const [],
    this.createdAt,
  });

  factory CompanyModel.fromJson(Map<String, dynamic> json) {
    return CompanyModel(
      id: json['id'] as String? ?? '',
      employerId: json['employer_id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      businessType: json['business_type'] as String?,
      address: json['address'] as String?,
      website: json['website'] as String?,
      description: json['description'] as String?,
      industryCategory: json['industry_category'] as String?,
      companySize: json['company_size'] as String?,
      logoUrl: json['logo_url'] as String?,
      photoUrl: json['photo_url'] as String?,
      gstNumber: json['gst_number'] as String?,
      panAadharDoc: json['pan_aadhar_doc'] as String?,
      hrName: json['hr_name'] as String?,
      hrEmail: json['hr_email'] as String?,
      hrPhone: json['hr_phone'] as String?,
      isVerified: json['is_verified'] as bool? ?? false,
      verificationStatus: json['verification_status'] as String? ?? 'pending',
      officeLocations: (json['office_locations'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'employer_id': employerId,
        'name': name,
        'business_type': businessType,
        'address': address,
        'website': website,
        'description': description,
        'industry_category': industryCategory,
        'company_size': companySize,
        'logo_url': logoUrl,
        'photo_url': photoUrl,
        'gst_number': gstNumber,
        'hr_name': hrName,
        'hr_email': hrEmail,
        'hr_phone': hrPhone,
        'is_verified': isVerified,
        'verification_status': verificationStatus,
        'office_locations': officeLocations,
      };
}
