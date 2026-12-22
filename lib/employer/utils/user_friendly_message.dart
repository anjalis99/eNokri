import 'package:get/get.dart';

import '../localization/translation_keys.dart';
import '../network/api_exception.dart';
import 'helpers.dart';

/// Maps technical API / network messages to short user-friendly copy.
class UserFriendlyMessage {
  UserFriendlyMessage._();

  /// Operator precedence: pending check before generic forbidden.
  static String fromException(ApiException e, {bool isLoginFlow = false}) {
    final server = e.message.trim();

    // 422 / validation / business errors → show API message exactly.
    if (server.isNotEmpty &&
        !_isTechnical(server) &&
        (e.statusCode == 422 ||
            e.statusCode == 400 ||
            e.type == ApiExceptionType.badRequest)) {
      return server;
    }

    final pending = Helpers.asBool(e.data?['pending_approval']) ||
        Helpers.asBool(e.data?['pending_admin_approval']) ||
        ((e.type == ApiExceptionType.forbidden || e.statusCode == 403) &&
            _looksPending(e.message));
    if (pending) {
      return server.isNotEmpty && !_isTechnical(server)
          ? server
          : TKeys.pendingAdminApproval.tr;
    }

    if (e.type == ApiExceptionType.noInternet) {
      return TKeys.noInternetMsg.tr;
    }
    if (e.type == ApiExceptionType.timeout) {
      return TKeys.requestTimedOut.tr;
    }
    if (e.type == ApiExceptionType.unauthorized) {
      return TKeys.sessionExpired.tr;
    }
    if (e.type == ApiExceptionType.notFound || e.statusCode == 404) {
      if (isLoginFlow) return TKeys.accountNotFound.tr;
      final lower = server.toLowerCase();
      if (lower.contains('userjobrequirement') ||
          lower.contains('no query results for model')) {
        return TKeys.hireRequirementNotFound.tr;
      }
      if (server.isNotEmpty &&
          !_isTechnical(server) &&
          !server.toLowerCase().contains('route')) {
        return server;
      }
      return TKeys.resourceNotFoundFriendly.tr;
    }
    if (e.type == ApiExceptionType.forbidden || e.statusCode == 403) {
      return _preferServerOr(e.message, TKeys.accessDeniedFriendly.tr);
    }
    if (e.type == ApiExceptionType.badRequest ||
        e.statusCode == 400 ||
        e.statusCode == 422) {
      return _preferServerOr(e.message, TKeys.invalidRequestFriendly.tr);
    }
    if (e.type == ApiExceptionType.serverError) {
      return _preferServerOr(e.message, TKeys.serverErrorFriendly.tr);
    }

    return fromRaw(e.message, isLoginFlow: isLoginFlow);
  }

  static String fromRaw(String? raw, {bool isLoginFlow = false}) {
    final msg = (raw ?? '').trim();
    if (msg.isEmpty) return TKeys.somethingWentWrong.tr;

    // Exact API business messages (hire / validation / upload) — never replace.
    if (!_isTechnical(msg)) {
      final lower = msg.toLowerCase();
      if (lower.contains('already been hired') ||
          lower.contains('hired by another employer') ||
          lower.contains('already hired') ||
          lower.contains('failed to upload') ||
          lower.contains('pan card') ||
          lower.contains('aadhaar')) {
        return msg;
      }
    }

    final lower = msg.toLowerCase();

    if (_looksPending(msg)) {
      return msg.contains('admin approval') || msg.contains('wait for admin')
          ? msg
          : TKeys.pendingAdminApproval.tr;
    }

    if (lower.contains('userjobrequirement') ||
        lower.contains('no query results for model')) {
      return TKeys.hireRequirementNotFound.tr;
    }

    if (lower.contains('requested resource not found') ||
        lower.contains('could not be found') ||
        lower.contains('the route') ||
        lower == 'not found' ||
        lower.contains('404')) {
      return isLoginFlow
          ? TKeys.accountNotFound.tr
          : TKeys.resourceNotFoundFriendly.tr;
    }

    if (lower.contains('unauthenticated') ||
        lower.contains('unauthorized') ||
        lower.contains('token expired') ||
        lower.contains('session expired')) {
      return TKeys.sessionExpired.tr;
    }

    if (lower.contains('unprocessable') ||
        lower.contains('validation') ||
        lower.contains('invalid credentials')) {
      return _isTechnical(msg) ? TKeys.invalidRequestFriendly.tr : msg;
    }

    if (lower.contains('too many') || lower.contains('rate limit')) {
      return TKeys.tooManyAttempts.tr;
    }

    if (lower.contains('server error') ||
        lower.contains('internal server') ||
        lower.contains('502') ||
        lower.contains('503')) {
      return TKeys.serverErrorFriendly.tr;
    }

    if (lower.contains('network') ||
        lower.contains('socket') ||
        lower.contains('connection')) {
      return TKeys.noInternetMsg.tr;
    }

    if (_isTechnical(msg)) return TKeys.somethingWentWrong.tr;
    return msg;
  }

  static bool _looksPending(String message) {
    final lower = message.toLowerCase();
    return lower.contains('pending') ||
        lower.contains('admin approval') ||
        lower.contains('not approved') ||
        lower.contains('awaiting approval');
  }

  static bool _isTechnical(String message) {
    final lower = message.toLowerCase();
    const technical = [
      'requested resource not found',
      'could not be found',
      'the route',
      'route api',
      'stack trace',
      'sqlstate',
      'eloquent',
      'undefined index',
      'null pointer',
      'http exception',
      'dioerror',
      'dioexception',
      'status code',
      'route [',
      'class "',
      'razorpay',
      'pending checkout',
      'prefer one call',
      'optional:',
      'checkout created',
      'api/v1/',
      'no query results for model',
    ];
    return technical.any(lower.contains);
  }

  static String _preferServerOr(String? server, String fallback) {
    final msg = (server ?? '').trim();
    if (msg.isEmpty || _isTechnical(msg)) return fallback;
    return msg;
  }
}
