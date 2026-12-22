import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../../core/base_controller.dart';
import '../../../network/api_exception.dart';
import '../../../repositories/profile_repository.dart';
import '../../../utils/validators.dart';
import '../../../utils/form_focus_helper.dart';
import '../../../widgets/common_button.dart';
import '../../../widgets/common_text_field.dart';
import '../../../localization/translation_keys.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../../utils/app_navigator.dart';

// ─── Controller ────────────────────────────────────────────────────────────

class HrInfoController extends BaseController {
  HrInfoController({ProfileRepository? repository})
      : _repo = repository ?? ProfileRepository();

  final ProfileRepository _repo;

  final nameCtrl = TextEditingController();
  final mobileCtrl = TextEditingController();
  final emailCtrl = TextEditingController();
  final formKey = GlobalKey<FormState>();
  final isInitialLoading = true.obs;
  final isSaving = false.obs;

  @override
  void onInit() {
    super.onInit();
    loadHrInfo();
  }

  @override
  void onClose() {
    nameCtrl.dispose();
    mobileCtrl.dispose();
    emailCtrl.dispose();
    super.onClose();
  }

  ({String name, String mobile, String email}) _readHrFields(
    Map<String, dynamic> data,
  ) {
    final nested = data['hr_profile'] ?? data['hr'] ?? data['profile'];
    final fields = nested is Map ? {...data, ...nested} : data;
    return (
      name: (fields['hr_name'] ?? fields['name'] ?? '').toString().trim(),
      mobile: Validators.normalizeIndianMobile(
        (fields['hr_mobile'] ??
                fields['hr_phone'] ??
                fields['hr_mobile_display'] ??
                fields['mobile'] ??
                '')
            .toString(),
      ) ?? '',
      email: (fields['hr_email'] ?? fields['email'] ?? '').toString().trim(),
    );
  }

  Future<void> loadHrInfo() async {
    isInitialLoading.value = true;
    try {
      final result = await _repo.getHrProfile();
      if (isClosed) return;
      if (result.success && result.data != null) {
        final saved = _readHrFields(result.data!);
        nameCtrl.text = saved.name;
        mobileCtrl.text = saved.mobile;
        emailCtrl.text = saved.email;
      } else if (!result.success) {
        showError(result.message);
      }
    } catch (e) {
      if (isClosed) return;
      if (e is ApiException) {
        showError(e.message);
      } else {
        handleException(e);
      }
    } finally {
      if (!isClosed) isInitialLoading.value = false;
    }
  }

  Future<void> saveHrInfo() async {
    if (isInitialLoading.value || isSaving.value) return;
    if (!FormFocusHelper.validateAndFocus(formKey)) return;

    final name = nameCtrl.text.trim();
    final mobile = Validators.normalizeIndianMobile(mobileCtrl.text);
    final email = emailCtrl.text.trim();
    if (mobile == null) return;

    FocusManager.instance.primaryFocus?.unfocus();
    isSaving.value = true;
    try {
      final result = await _repo.updateHrProfile({
        'hr_name': name,
        'hr_mobile': mobile,
        'hr_email': email,
      });
      if (isClosed) return;
      if (!result.success) {
        showError(_friendlyHrError(result.message));
        return;
      }

      final confirmed = await _repo.getHrProfile();
      if (isClosed) return;
      final saved = confirmed.success && confirmed.data != null
          ? _readHrFields(confirmed.data!)
          : null;
      if (saved == null ||
          saved.name != name ||
          saved.mobile != mobile ||
          saved.email.toLowerCase() != email.toLowerCase()) {
        showError(TKeys.hrInfoSaveUnconfirmed.tr);
        return;
      }

      nameCtrl.text = saved.name;
      mobileCtrl.text = saved.mobile;
      emailCtrl.text = saved.email;
      Get.back();
      showSuccess(TKeys.hrInfoUpdatedSuccess.tr);
    } catch (e) {
      if (isClosed) return;
      if (e is ApiException) {
        showError(_friendlyHrError(e.message));
      } else {
        handleException(e);
      }
    } finally {
      if (!isClosed) isSaving.value = false;
    }
  }

  String _friendlyHrError(String raw) {
    final lower = raw.toLowerCase();
    if (lower.contains('hr mobile') && lower.contains('format')) {
      return 'Enter a valid 10-digit mobile number starting with 6, 7, 8 or 9';
    }
    return raw;
  }
}

// ─── Screen ────────────────────────────────────────────────────────────────

class HrInfoScreen extends StatelessWidget {
  const HrInfoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.isRegistered<HrInfoController>()
        ? Get.find<HrInfoController>()
        : Get.put(HrInfoController());

    return SafeArea(
      top: false,
      bottom: true,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: AppColors.screenBackground,
          elevation: 0,
          centerTitle: true,
          leading: IconButton(
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              color: Colors.black,
              size: 20,
            ),
            onPressed: () => AppNavigator.back(),
          ),
          title: Text(
            TKeys.hrInformation.tr,
            style: AppTextStyles.heading4.copyWith(
              color: Colors.black,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        body: Obx(() {
          if (ctrl.isInitialLoading.value) {
            return const Center(child: CircularProgressIndicator());
          }
          return Form(
            key: ctrl.formKey,
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 24.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // HR Name
                  AppTextField(
                    label: TKeys.hrName.tr,
                    hint: 'Shreya Patel',
                    controller: ctrl.nameCtrl,
                    textInputAction: TextInputAction.next,
                    validator: (v) => Validators.required(v, TKeys.hrName.tr),
                  ),
                  SizedBox(height: 20.h),

                  // Contact Number
                  AppTextField(
                    label: TKeys.contactNumber.tr,
                    hint: '9512345780',
                    controller: ctrl.mobileCtrl,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.next,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(10),
                    ],
                    prefixIcon: Padding(
                      padding: EdgeInsetsDirectional.only(start: 14.w, end: 0),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '+91',
                            style: AppTextStyles.inputText.copyWith(
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          SizedBox(width: 8.w),
                          Container(
                            width: 1,
                            height: 20.h,
                            color: AppColors.borderLight,
                          ),
                          SizedBox(width: 4.w),
                        ],
                      ),
                    ),
                    prefixIconConstraints: const BoxConstraints(
                      minWidth: 0,
                      minHeight: 0,
                    ),
                    validator: Validators.mobile,
                  ),
                  SizedBox(height: 20.h),

                  // Email ID
                  AppTextField(
                    label: TKeys.emailId.tr,
                    hint: 'hr@example.com',
                    controller: ctrl.emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.done,
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return TKeys.hrEmailRequired.tr;
                      }
                      return Validators.email(v);
                    },
                  ),
                ],
              ),
            ),
          );
        }),
        bottomNavigationBar: Padding(
          padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 24.h),
          child: Obx(
            () => AppButton(
              label: TKeys.update.tr,
              isLoading: ctrl.isSaving.value,
              onPressed: ctrl.isInitialLoading.value ? null : ctrl.saveHrInfo,
            ),
          ),
        ),
      ),
    );
  }
}
