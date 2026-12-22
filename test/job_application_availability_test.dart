import 'package:flutter_test/flutter_test.dart';
import 'package:ohoenokri/app/data/job_model.dart';
import 'package:ohoenokri/app/data/jobs_response_parser.dart';
import 'package:ohoenokri/employer/modules/jobs/create_job_controller.dart';

void main() {
  test('new provider jobs default to active publication', () {
    final controller = CreateJobController();
    addTearDown(controller.onClose);
    expect(controller.selectedStatus.value, 'active');
  });

  test('explicitly closed and filled jobs cannot open the apply form', () {
    expect(
      JobModel.fromJson({'id': 4, 'status': 'draft'}).applicationAvailability,
      JobApplicationAvailability.closed,
    );
    expect(
      JobModel.fromJson({'id': 5, 'is_active': false}).applicationAvailability,
      JobApplicationAvailability.closed,
    );
    expect(
      JobModel.fromJson({
        'id': 6,
        'status': 'active',
        'remaining_openings': 0,
      }).applicationAvailability,
      JobApplicationAvailability.filled,
    );
    expect(
      JobModel.fromJson({'id': 7, 'status': 'active'}).applicationAvailability,
      JobApplicationAvailability.open,
    );
  });

  for (final openings in [1, 2, 3]) {
    test('$openings openings fill only after $openings hires', () {
      Map<String, dynamic> job(int hired) => {
        'id': 42,
        'status': 'active',
        'number_of_openings': '$openings',
        'applicants_count': openings + 3,
        'candidate_counts': {'hired': hired},
      };

      expect(JobModel.fromJson(job(openings - 1)).applicationAvailability,
          JobApplicationAvailability.open);
      expect(JobModel.fromJson(job(openings)).applicationAvailability,
          JobApplicationAvailability.filled);

      final response = {
        'data': {
          'items': [job(openings), {...job(openings - 1), 'id': 43}],
          'recommended_jobs': [job(openings)],
        },
      };
      expect(JobsResponseParser.parseItems(response).map((job) => job.id), [43]);
      expect(JobsResponseParser.parseRecommended(response), isEmpty);
      expect(JobsResponseParser.parseRawItems(response), hasLength(2));
    });
  }

  test('a posting with an unknown opening count does not inherit a one-slot limit', () {
    final job = JobModel.fromJson({
      'id': 42,
      'status': 'active',
      'applications_count': 3,
    });
    expect(job.applicationAvailability, JobApplicationAvailability.open);
    expect(job.applicationCapacity?.openings, isNull);
  });

  test('a legacy listing without availability can still submit', () {
    expect(
      JobModel.fromJson({'id': 4, 'total_openings': 1}).applicationAvailability,
      isNull,
    );
  });

  test('the server rejection on the apply screen marks the job closed', () {
    expect(
      JobApplicationAvailability.fromApplyError(
        'This job is not open for applications.',
      ),
      JobApplicationAvailability.closed,
    );
    expect(
      JobApplicationAvailability.fromApplyError('Please attach your resume.'),
      isNull,
    );
  });
}
