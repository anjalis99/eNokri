import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Response, FormData;
import 'package:get_storage/get_storage.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ohoenokri/app/controllers/auth_controller.dart';
import 'package:ohoenokri/app/data/api_service.dart';
import 'package:ohoenokri/app/data/api_config.dart';
import 'package:ohoenokri/app/controllers/otp_controller.dart';
import 'package:ohoenokri/employer/network/api_client.dart';
import 'package:ohoenokri/app/routes/app_pages.dart';
import 'package:ohoenokri/employer/models/common_response_model.dart';
import 'package:ohoenokri/employer/modules/auth/auth_controller.dart';
import 'package:ohoenokri/employer/network/api_interceptor.dart';
import 'package:ohoenokri/employer/repositories/auth_repository.dart';
import 'package:ohoenokri/employer/routes/app_routes.dart';
import 'package:ohoenokri/shared/auth/pending_otp_session.dart';

const _mobile = '9876543210';
const _registered = 'This mobile number is already registered. Please login.';

class _RecordingClient implements ApiClient {
  final paths = <String>[];

  @override
  Future<dynamic> post(String path, {dynamic data, Map<String, dynamic>? queryParams}) async {
    paths.add(path);
    return <String, dynamic>{'success': true, 'data': <String, dynamic>{}};
  }

  @override
  Future<dynamic> upload(String path, {
    required FormData formData,
    void Function(int, int)? onSendProgress,
  }) => post(path);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _RoutingRepository extends AuthRepository {
  @override
  final _RecordingClient client = _RecordingClient();
}

class _EmployerRepository extends AuthRepository {
  _EmployerRepository(this.scenario);

  final String scenario;
  int sends = 0;
  int resends = 0;

  @override
  Future<CommonResponseModel<Map<String, dynamic>>> sendRegisterOtp(
    String mobile,
  ) async {
    expect(mobile, _mobile);
    sends++;
    if (scenario == '409') {
      final request = RequestOptions(path: '/auth/employer/register/send-otp');
      throw ApiInterceptor.handleDioError(DioException.badResponse(
        statusCode: 409,
        requestOptions: request,
        response: Response<void>(requestOptions: request, statusCode: 409),
      ));
    }
    return CommonResponseModel(
      success: scenario != 'message',
      message: scenario == 'message' ? _registered : '',
      data: {'can_login': scenario == 'can_login'},
    );
  }

  @override
  Future<CommonResponseModel<Map<String, dynamic>>> resendRegisterOtp(String mobile) async {
    resends++;
    return const CommonResponseModel(success: false, message: '');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory storage;
  setUpAll(() async {
    storage = await Directory.systemTemp.createTemp('enokri_signup_test_');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async => storage.path,
        );
    await GetStorage('GetStorage', storage.path).initStorage;
  });
  tearDown(() async {
    PendingOtpSession.clear();
    await GetStorage().save();
    Get.reset();
  });

  for (final login in [true, false]) {
    testWidgets('employer OTP routes login=$login', (tester) async {
      final repo = _RoutingRepository();
      final provider = Get.put(EmployerAuthController('fixture', repository: repo));
      provider.mobileCtrl.text = _mobile;
      provider.setTermsAccepted(true);
      await tester.pumpWidget(GetMaterialApp(
        home: const Scaffold(),
        getPages: [
          GetPage(name: AppRoutes.otpVerification, page: () => const Scaffold(body: Text('OTP'))),
        ],
      ));
      if (login) {
        await provider.sendLoginOtp();
      } else {
        await provider.sendRegistrationOtp();
      }
      await tester.pumpAndSettle();
      expect(find.text('OTP'), findsOneWidget);
      expect(PendingOtpSession.read()?.isLogin, login);
      if (login) {
        await repo.verifyLoginOtp(mobile: _mobile, otp: '1234');
        await repo.resendLoginOtp(_mobile);
      } else {
        await repo.verifyRegisterOtp(mobile: _mobile, otp: '1234');
        await repo.resendRegisterOtp(_mobile);
        await repo.registerProfile(
          mobile: _mobile, fullName: 'Fixture', email: 'qa@example.invalid',
          address: 'Fixture', cityId: '1', localityId: '1', idDocumentType: 'pan',
        );
      }
      final prefix = login ? '/auth/employer/login' : '/auth/employer/register';
      expect(repo.client.paths, [
        '$prefix/send-otp', '$prefix/verify-otp', '$prefix/resend-otp',
        if (!login) '$prefix/profile',
      ]);
      Get.delete<EmployerAuthController>(force: true);
      await tester.pump();
    });

    testWidgets('restored seeker OTP routes login=$login', (tester) async {
      final paths = <String>[];
      final client = MockClient((request) async {
        paths.add('${request.method} ${request.url.path}');
        return http.Response('{"success":false,"message":"fixture"}', 422);
      });
      addTearDown(client.close);
      await tester.pumpWidget(GetMaterialApp(home: const Scaffold()));
      PendingOtpSession.saveUser(phone: _mobile, isRegister: !login);
      final otp = Get.put(OtpController(
        apiService: ApiService.withClient(client), authToken: () async => '',
      ));
      otp.timerSeconds.value = 0;
      await otp.resendOtp();
      otp.onOtpCompleted('1234');
      otp.verify();
      await tester.pumpAndSettle();
      final prefix = login ? '/api/v1/auth/login' : '/api/v1/auth/mobile';
      expect(paths, ['POST $prefix/resend-otp', 'POST $prefix/verify-otp']);
      expect(ApiConfig.registerEndpoint, '/auth/register');
      Get.delete<OtpController>(force: true);
      await tester.pump();
    });
  }

  for (final (status, success, message, opensOtp) in [
    (409, false, _registered, false),
    (409, true, _registered, false),
    (200, true, '', true),
    (200, true, _registered, true),
  ]) {
    testWidgets('seeker login routes correctly ($status, $success, "$message")', (tester) async {
      final paths = <String>[];
      final client = MockClient((request) async {
        paths.add('${request.method} ${request.url.path}');
        return http.Response(
          '{"success":$success,"message":"$message","data":{}}',
          status,
        );
      });
      addTearDown(client.close);
      final user = Get.put(AuthController(apiService: ApiService.withClient(client)));
      user.mobileCtrl.text = _mobile;
      await tester.pumpWidget(GetMaterialApp(
        home: const Scaffold(body: Text('Login')),
        getPages: [
          GetPage(name: Routes.otp, page: () => const Scaffold(body: Text('OTP screen'))),
        ],
      ));
      unawaited(user.sendLoginOtp());
      await tester.pumpAndSettle();
      expect(paths, ['POST /api/v1/auth/login/send-otp']);
      expect(find.text(_registered), findsNothing);
      expect(find.text('OTP screen'), opensOtp ? findsOneWidget : findsNothing);
      expect(PendingOtpSession.read()?.isRegister, opensOtp ? false : null);
      expect(user.isLoading.value, isFalse);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    });
  }

  for (final employer in [false, true]) {
    for (final scenario in ['409', 'can_login', 'message', 'success']) {
      testWidgets('${employer ? 'employer' : 'seeker'} signup $scenario', (
        tester,
      ) async {
        final repository = _EmployerRepository(scenario);
        var sent = 0;
        final client = MockClient((request) async {
          expect(request.url.path, '/api/v1/auth/mobile/send-otp');
          expect(request.method, 'POST');
          expect(request.body, contains(_mobile));
          sent++;
          if (scenario == 'message') {
            return http.Response('{"success":false,"message":"$_registered"}', 422);
          }
          return scenario == '409'
              ? http.Response('', 409)
              : http.Response(
                  '{"success":true,"data":{"can_login":${scenario == 'can_login'}}}',
                  200,
                );
        });
        addTearDown(client.close);
        final user = Get.put(AuthController(apiService: ApiService.withClient(client)));
        final provider = Get.put(EmployerAuthController('fixture', repository: repository));
        final mobile = employer ? provider.mobileCtrl : user.mobileCtrl;
        final loginRoute = employer ? AppRoutes.login : Routes.login;
        final otpRoute = employer ? AppRoutes.otpVerification : Routes.otp;
        mobile.text = _mobile;
        provider.setTermsAccepted(true);

        if (scenario != 'success') {
          if (employer) {
            PendingOtpSession.saveEmployer(mobile: _mobile, isLogin: false);
          } else {
            PendingOtpSession.saveUser(phone: _mobile, isRegister: true);
          }
        }

        await tester.pumpWidget(GetMaterialApp(
          home: Scaffold(
            body: TextButton(
              onPressed: () {
                unawaited(employer
                    ? provider.sendRegistrationOtp()
                    : user.sendRegistrationOtp());
              },
              child: const Text('Submit signup'),
            ),
          ),
          getPages: [
            GetPage(name: loginRoute, page: () => const Scaffold(body: Text('Role login'))),
            GetPage(name: otpRoute, page: () => const Scaffold(body: Text('Role OTP'))),
          ],
        ));
        await tester.tap(find.text('Submit signup'));
        await tester.pumpAndSettle();
        expect(employer ? repository.sends : sent, 1);
        if (scenario == 'success') {
          expect(find.text('Role OTP'), findsOneWidget);
          expect(PendingOtpSession.read()?.isRegister, isTrue);
          Get.delete<EmployerAuthController>(force: true);
          await tester.pump();
          return;
        }

        expect(find.text('Role OTP'), findsNothing);
        expect(find.text(_registered), findsOneWidget);
        expect(mobile.text, isEmpty);
        expect(PendingOtpSession.read(), isNull);
        if (employer) {
          expect(provider.resendSeconds, 0);
          expect(provider.termsAccepted, isFalse);
          await provider.resendOtp();
          expect(repository.resends, 0);
        }
        await tester.tap(find.text('Login'));
        await tester.pumpAndSettle();
        expect(find.text('Role login'), findsOneWidget);
      });
    }
  }
}
