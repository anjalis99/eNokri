import 'package:flutter_test/flutter_test.dart';
import 'package:ohoenokri/app/data/jobs_response_parser.dart';

void main() {
  test('parsePagination accepts a generic Map payload', () {
    final response = {
      'success': true,
      'data': {
        'items': <Map<String, dynamic>>[],
        'pagination': <dynamic, dynamic>{
          'current_page': '1',
          'last_page': '3',
          'has_more': true,
        },
      },
    };

    final pagination = JobsResponseParser.parsePagination(response);
    expect(pagination, isNotNull);
    expect(
      JobsResponseParser.hasMorePages(
        pagination,
        page: 1,
        receivedCount: 20,
        perPage: 20,
      ),
      isTrue,
    );
  });

  test('hasMorePages uses last_page when has_more is missing', () {
    expect(
      JobsResponseParser.hasMorePages(
        {'current_page': 1, 'last_page': 2},
        page: 1,
        receivedCount: 20,
        perPage: 20,
      ),
      isTrue,
    );
    expect(
      JobsResponseParser.hasMorePages(
        {'current_page': 2, 'last_page': 2},
        page: 2,
        receivedCount: 4,
        perPage: 20,
      ),
      isFalse,
    );
  });

  test('parseRawItems falls back to jobs when items is empty', () {
    final response = {
      'success': true,
      'data': {
        'items': <Map<String, dynamic>>[],
        'jobs': [
          {'id': 9, 'title': 'Helper'},
        ],
      },
    };
    expect(JobsResponseParser.parseRawItems(response).single['id'], 9);
  });
}
