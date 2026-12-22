import 'api_service.dart';
import 'jobs_response_parser.dart';

/// GET a job list endpoint and return the decoded body.
typedef JobsFetcher = Future<dynamic> Function(String endpoint);

class JobsFetch {
  /// Bearer token when logged in (education-aware results); falls back to a
  /// plain GET for guests or when the authed call fails (e.g. expired token).
  static Future<dynamic> authThenGuest(
    String endpoint, {
    JobsFetcher? authGet,
    JobsFetcher? guestGet,
  }) async {
    dynamic response;
    try {
      response = await (authGet ?? ApiService().getAuth)(endpoint);
    } catch (_) {
      response = null;
    }
    if (JobsResponseParser.isOk(response)) return response;
    return (guestGet ?? ApiService().get)(endpoint);
  }
}
