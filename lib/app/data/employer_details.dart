class EmployerDetails {
  final String companyName;
  final String contactName;
  final String phone;
  final String email;
  final String address;
  final String city;
  final String profile;
  final String website;
  final String industry;

  const EmployerDetails({
    required this.companyName,
    required this.contactName,
    required this.phone,
    required this.email,
    required this.address,
    required this.city,
    required this.profile,
    required this.website,
    required this.industry,
  });

  static Map<String, dynamic> _map(Object? value) =>
      value is Map ? Map<String, dynamic>.from(value) : const {};

  static String _first(Iterable<Object?> values) {
    for (final value in values) {
      final text = value?.toString().trim() ?? '';
      if (text.isNotEmpty && text.toLowerCase() != 'null') return text;
    }
    return '';
  }

  factory EmployerDetails.fromJson(Map<String, dynamic> json) {
    final company = _map(json['company']);
    final city = _map(json['city']);
    return EmployerDetails(
      companyName: _first([json['company_name'], company['company_name'], company['name'], json['business_name']]),
      contactName: _first([json['contact_person'], json['employer_name'], json['hr_name'], json['name'], company['contact_person'], company['hr_name']]),
      phone: _first([json['contact_number'], json['phone'], json['mobile'], json['hr_phone'], company['phone'], company['mobile'], company['hr_phone']]),
      email: _first([json['email'], json['email_address'], json['hr_email'], company['email'], company['hr_email']]),
      address: _first([json['company_address'], json['address'], company['company_address'], company['address']]),
      city: _first([json['city_name'], city['name'], json['district_name'], company['city_name']]),
      profile: _first([json['company_profile'], json['company_description'], json['profile'], json['description'], company['company_description'], company['description']]),
      website: _first([json['website'], company['website']]),
      industry: _first([json['industry_name'], json['industry'], company['industry_name']]),
    );
  }

  bool get hasAnyInformation => [companyName, contactName, phone, email, address, city, profile, website, industry]
      .any((value) => value.isNotEmpty);
}
