import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_storage/get_storage.dart';
import 'package:ohoenokri/employer/models/common_response_model.dart';
import 'package:ohoenokri/employer/models/user_requirement_model.dart';
import 'package:ohoenokri/employer/modules/job_requests/job_request_detail_controller.dart';
import 'package:ohoenokri/employer/repositories/user_requirement_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory storage;

  setUpAll(() async {
    storage = await Directory.systemTemp.createTemp('enokri_hire_test_');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async => storage.path,
        );
    await GetStorage('employer', storage.path).initStorage;
  });
  tearDownAll(() async {
    try {
      await storage.delete(recursive: true);
    } on PathAccessException {
      // GetStorage can hold its data file open until the test process exits.
    }
  });

  for (final allowed in [true, false, null]) {
    test('Hire respects explicit permission $allowed and keeps the route ID', () async {
      final repository = _Requests(allowed);
      final controller = EmployerJobRequestDetailController(repository: repository)
        ..requirementId = '42';
      await controller.loadDetail();
      expect(repository.requestedId, '42');
      expect(controller.requirementId, '42');
      expect(controller.statusTab, 'shortlisted');
      expect(controller.canHire, allowed != false);
    });
  }
}

class _Requests extends UserRequirementRepository {
  _Requests(this.allowed);

  final bool? allowed;
  String? requestedId;

  @override
  Future<CommonResponseModel<UserRequirementModel>> getUserRequirementDetail(
    String requirementId,
  ) async {
    requestedId = requirementId;
    return CommonResponseModel(
      success: true,
      message: '',
      data: UserRequirementModel.fromJson({
        'id': 99,
        'status': 'shortlisted',
        if (allowed != null) 'actions': {'can_hire': allowed},
      }),
    );
  }
}
