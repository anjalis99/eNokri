import '../utils/candidate_premium.dart';
import '../utils/candidate_bookmark_identity.dart';
import '../utils/helpers.dart';

class CandidateModel {
  final String id;
  final String userId;
  final String jobId;
  final String name;
  final String? mobile;
  final String? phone; // alias for mobile
  final String? email;
  final String? profilePhoto;
  final String? qualification;
  final String? experience;
  final List<String> skills;
  final String? currentLocation;
  final String? resumeUrl;
  final String status;
  final bool isSaved;
  final DateTime? appliedAt;
  final String? currentRole;
  final String? jobTitle;
  final String? education;
  final bool isPremium;
  final String? premiumBadge;

  const CandidateModel({
    required this.id,
    this.userId = '',
    required this.jobId,
    required this.name,
    this.mobile,
    this.phone,
    this.email,
    this.profilePhoto,
    this.qualification,
    this.experience,
    this.skills = const [],
    this.currentLocation,
    this.resumeUrl,
    this.status = 'applied',
    this.isSaved = false,
    this.appliedAt,
    this.currentRole,
    this.jobTitle,
    this.education,
    this.isPremium = false,
    this.premiumBadge,
  });

  factory CandidateModel.fromJson(Map<String, dynamic> json) {
    final map = Map<String, dynamic>.from(json);
    final tab = (map['candidate_tab'] ?? map['status_tab'] ?? '').toString();
    return CandidateModel(
      id: json['id']?.toString() ?? '',
      userId: candidateBookmarkUserId(json),
      jobId: json['job_id']?.toString() ?? '',
      name: json['name'] as String? ?? '',
      mobile: json['mobile'] as String?,
      phone: json['phone'] as String? ?? json['mobile'] as String?,
      email: json['email'] as String?,
      profilePhoto: json['profile_photo'] as String?,
      qualification: json['qualification'] as String?,
      experience: json['experience'] as String?,
      skills: (json['skills'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      currentLocation: json['current_location'] as String?,
      resumeUrl: json['resume_url'] as String?,
      status: Helpers.resolveCandidateStatus(map, tab: tab),
      isSaved: json['is_saved'] as bool? ?? false,
      appliedAt: json['applied_at'] != null
          ? DateTime.tryParse(json['applied_at'] as String)
          : null,
      currentRole: json['current_role'] as String?,
      jobTitle: json['job_title'] as String?,
      education: json['education'] as String?,
      isPremium: CandidatePremium.isPremium(json),
      premiumBadge: CandidatePremium.badge(json),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        if (userId.isNotEmpty) 'user_id': userId,
        'job_id': jobId,
        'name': name,
        'mobile': mobile,
        'phone': phone,
        'email': email,
        'profile_photo': profilePhoto,
        'qualification': qualification,
        'experience': experience,
        'skills': skills,
        'current_location': currentLocation,
        'resume_url': resumeUrl,
        'status': status,
        'is_saved': isSaved,
        'current_role': currentRole,
        'job_title': jobTitle,
        'education': education,
        'is_premium': isPremium,
        'premium_badge': premiumBadge,
      };

  CandidateModel copyWith({String? status, bool? isSaved}) {
    return CandidateModel(
      id: id,
      userId: userId,
      jobId: jobId,
      name: name,
      mobile: mobile,
      phone: phone,
      email: email,
      profilePhoto: profilePhoto,
      qualification: qualification,
      experience: experience,
      skills: skills,
      currentLocation: currentLocation,
      resumeUrl: resumeUrl,
      status: status ?? this.status,
      isSaved: isSaved ?? this.isSaved,
      appliedAt: appliedAt,
      currentRole: currentRole,
      jobTitle: jobTitle,
      education: education,
      isPremium: isPremium,
      premiumBadge: premiumBadge,
    );
  }
}

