import 'package:flutter/material.dart';
import 'package:get/get.dart';

const registeredMessage = 'This mobile number is already registered. Please login.';

bool isRegistrationPrompt(String message) =>
    message.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ') ==
    registeredMessage.toLowerCase();

bool registrationRequiresLogin({
  int? statusCode,
  Object? data,
  String message = '',
}) {
  if (statusCode == 409 || isRegistrationPrompt(message)) return true;
  if (data is! Map) return false;
  final flag = data['can_login'];
  return flag == true || flag == 1 || flag == 'true';
}

Future<bool> showRegistrationConflict() async =>
    await Get.dialog<bool>(
      AlertDialog(
        content: const Text(registeredMessage),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Get.back(result: true),
            child: const Text('Login'),
          ),
        ],
      ),
    ) ??
    false;
