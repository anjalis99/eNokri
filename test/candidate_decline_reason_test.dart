import 'package:flutter_test/flutter_test.dart';
import 'package:ohoenokri/shared/rejection_reason.dart';

void main() {
  test('reads a candidate decline even while the employer status is shortlisted', () {
    expect(candidateRejectionReasonFromJson({
      'employer_action': {'status': 'shortlisted'},
      'application': {'user_rejection_reason': '  Schedule conflict  '},
    }), 'Schedule conflict');
  });

  test('reads a reason from a structured candidate decline response', () {
    expect(candidateRejectionReasonFromJson({
      'messaging': {
        'user_response': {'action': 'decline', 'text': 'I accepted another offer.'},
      },
    }), 'I accepted another offer.');
  });

  test('an employer rejection and a normal reply stay separate', () {
    final payload = {
      'status': 'rejected',
      'rejection_reason': 'Role requirements not met',
      'user_response': 'Thank you',
    };
    expect(candidateRejectionReasonFromJson(payload), isNull);
    expect(rejectionReasonFromJson(payload), 'Role requirements not met');
  });

  test('reads the generic reason when the candidate explicitly rejected', () {
    expect(candidateRejectionReasonFromJson({
      'status': 'rejected',
      'rejected_by': 'candidate',
      'rejection_reason': 'Schedule conflict',
    }), 'Schedule conflict');
  });
}
