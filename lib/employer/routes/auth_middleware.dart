import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/session/account_type.dart';
import '../../core/session/session_manager.dart';
import 'app_routes.dart';

class AuthMiddleware extends GetMiddleware {
  @override
  int? get priority => 1;

  @override
  RouteSettings? redirect(String? route) {
    if (SessionManager.activeType != AccountType.employer ||
        !SessionManager.hasEmployerSession) {
      return const RouteSettings(name: AppRoutes.login);
    }
    return null;
  }
}
