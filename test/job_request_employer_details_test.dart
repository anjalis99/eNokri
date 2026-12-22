import 'package:flutter_test/flutter_test.dart';
import 'package:ohoenokri/app/data/job_request_model.dart';

void main() {
  final employer = {
    'company_name': 'Bharat Stores',
    'contact_person': 'Asha',
    'phone': '9999999999',
    'email': 'asha@example.com',
    'company_address': 'Main Road',
    'city_name': 'Bhopal',
    'company_profile': 'Retail store',
  };

  test('employer details stay hidden before shortlisting', () {
    final request = JobRequestModel.fromJson({
      'id': 1,
      'status': 'active',
      'employer_details': employer,
    });
    expect(request.canViewEmployerDetails, isFalse);
    expect(request.employerDetails, isNull);
  });

  test('shortlisted response without employer data stays unavailable', () {
    final request = JobRequestModel.fromJson({
      'id': 1,
      'status': 'shortlisted',
    });
    expect(request.canViewEmployerDetails, isTrue);
    expect(request.employerDetails, isNull);
  });

  test('company and HR fields use employer profile field names', () {
    final request = JobRequestModel.fromJson({
      'id': 1,
      'status': 'shortlisted',
      'employer': {
        'company': {
          'name': 'Bharat Stores',
          'hr_name': 'Asha',
          'hr_phone': '9999999999',
          'hr_email': 'asha@example.com',
          'company_description': 'Retail store',
        },
      },
    });
    expect(request.employerDetails?.companyName, 'Bharat Stores');
    expect(request.employerDetails?.contactName, 'Asha');
    expect(request.employerDetails?.phone, '9999999999');
    expect(request.employerDetails?.email, 'asha@example.com');
    expect(request.employerDetails?.profile, 'Retail store');
  });

  test('hired requirement keeps employer details visible', () {
    final request = JobRequestModel.fromJson({
      'id': 1,
      'status': 'hired',
      'hired_employer': employer,
    });
    expect(request.canViewEmployerDetails, isTrue);
    expect(request.employerDetails?.companyName, 'Bharat Stores');
    expect(request.employerDetails?.contactName, 'Asha');
    expect(request.employerDetails?.phone, '9999999999');
    expect(request.employerDetails?.email, 'asha@example.com');
    expect(request.employerDetails?.address, 'Main Road');
    expect(request.employerDetails?.city, 'Bhopal');
  });

  test('shortlisted requirement exposes detail response employer', () {
    final request = JobRequestModel.fromJson({
      'id': 1,
      'status': 'shortlisted',
      'employer_details': employer,
    });
    expect(request.canViewEmployerDetails, isTrue);
    expect(request.employerDetails?.companyName, 'Bharat Stores');
    expect(request.employerDetails?.contactName, 'Asha');
    expect(request.employerDetails?.city, 'Bhopal');
  });
}
