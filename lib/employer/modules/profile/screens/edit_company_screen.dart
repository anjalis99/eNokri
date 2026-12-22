import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import '../../../repositories/profile_repository.dart';
import '../../../storage/app_preferences.dart';
import '../../../core/base_controller.dart';
import '../../../utils/validators.dart';
import '../../../utils/profile_sync.dart';
import '../../../utils/image_pick_crop.dart';
import '../../../utils/form_focus_helper.dart';
import '../../../widgets/common_button.dart';
import '../../../widgets/employer_form_layout.dart';
import '../../../widgets/common_text_field.dart';
import '../../../localization/translation_keys.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_sizes.dart';
import '../../../theme/app_text_styles.dart';
import '../../../utils/app_navigator.dart';

// ──────────────────────── Controller ──────────────────────────────
class EditCompanyController extends BaseController {
  final _repo = ProfileRepository();

  final nameCtrl = TextEditingController();
  final mobileCtrl = TextEditingController();
  final emailCtrl = TextEditingController();
  final addressCtrl = TextEditingController();
  final websiteCtrl = TextEditingController();
  final descriptionCtrl = TextEditingController();

  final selectedIndustryId = Rxn<int>();
  final selectedIndustryCategoryName = RxString('');
  final companySizeCtrl = TextEditingController();
  final _logoFile = Rxn<File>();
  final logoUrl = RxnString();

  final industries = RxList<Map<String, dynamic>>([]);
  final industriesLoading = true.obs;
  final formKey = GlobalKey<FormState>();

  File? get logoFile => _logoFile.value;

  @override
  void onInit() {
    super.onInit();
    _loadFromPrefs();
    _loadIndustryCategories();
  }

  void _loadFromPrefs() {
    final d = Map<String, dynamic>.from(AppPreferences.getUserData() ?? {});
    final c = Map<String, dynamic>.from(AppPreferences.getCompanyData() ?? {});

    nameCtrl.text = (d['company_name'] ?? c['company_name'] ?? c['name'] ?? '') as String;
    emailCtrl.text = (d['email'] ?? c['email'] ?? '') as String;
    addressCtrl.text = (d['company_address'] ?? c['company_address'] ?? c['address'] ?? '') as String;
    websiteCtrl.text = (d['website'] ?? c['website'] ?? '') as String;
    descriptionCtrl.text = (d['company_description'] ?? c['company_description'] ?? c['description'] ?? '') as String;

    // Mobile: strip +91 prefix
    final rawMobile = (d['mobile'] ?? c['mobile'] ?? '').toString();
    mobileCtrl.text = rawMobile.replaceAll(RegExp(r'^\+91\s*'), '');

    // Company size
    companySizeCtrl.text =
        (d['company_size'] ?? c['company_size'])?.toString() ?? '';

    // Logo URL
    logoUrl.value = (d['company_logo'] ?? c['logo_url'] ?? d['profile_photo'])
        ?.toString();

    // Industry
    final catId = d['industry_category_id'] ?? c['industry_category_id'];
    selectedIndustryId.value =
        catId is int ? catId : int.tryParse(catId?.toString() ?? '');

    final catMap = d['industry_category'];
    final catName = d['industry_type']?.toString() ??
        d['industry_display']?.toString() ??
        (catMap is Map ? catMap['name']?.toString() : null) ??
        c['industry_category']?.toString() ??
        '';
    selectedIndustryCategoryName.value = catName;
  }

  Future<void> _loadIndustryCategories() async {
    industriesLoading.value = true;
    try {
      final res = await _repo.getIndustryCategories();
      if (res.success && res.data != null && res.data!.isNotEmpty) {
        industries.assignAll(res.data!);
        // Ensure current selection exists in list
        if (selectedIndustryId.value != null &&
            !industries.any((e) => e['id'] == selectedIndustryId.value) &&
            selectedIndustryCategoryName.value.isNotEmpty) {
          industries.insert(0, {
            'id': selectedIndustryId.value,
            'name': selectedIndustryCategoryName.value,
          });
        }
      } else {
        _addCurrentIndustryFallback();
      }
    } catch (_) {
      _addCurrentIndustryFallback();
    } finally {
      industriesLoading.value = false;
    }
  }

  void _addCurrentIndustryFallback() {
    if (selectedIndustryId.value != null &&
        selectedIndustryCategoryName.value.isNotEmpty) {
      industries.assign({
        'id': selectedIndustryId.value,
        'name': selectedIndustryCategoryName.value,
      });
    }
  }

  Future<void> pickLogo(ImageSource source) async {
    Get.back();
    final file = await ImagePickCrop.pickAndCrop(
      source: source,
      title: TKeys.cropCompanyLogo.tr,
      circle: false,
      imageQuality: 70,
    );
    if (file != null) _logoFile.value = file;
  }

  Future<void> saveCompany() async {
    if (!FormFocusHelper.validateAndFocus(formKey)) return;
    setLoading();
    try {
      final result = await _repo.updateCompanyProfile(
        companyName: nameCtrl.text.trim(),
        industryCategoryId: selectedIndustryId.value!,
        mobile: mobileCtrl.text.trim(),
        email: emailCtrl.text.trim(),
        companyAddress: addressCtrl.text.trim(),
        companySize: companySizeCtrl.text.trim(),
        companyDescription: descriptionCtrl.text.trim(),
        website: websiteCtrl.text.trim().isNotEmpty
            ? websiteCtrl.text.trim()
            : null,
        logoFile: _logoFile.value,
      );
      setSuccess();
      if (result.success) {
        // Persist updated values
        final stored =
            Map<String, dynamic>.from(AppPreferences.getUserData() ?? {});
        stored['company_name'] = nameCtrl.text.trim();
        stored['email'] = emailCtrl.text.trim();
        stored['company_address'] = addressCtrl.text.trim();
        stored['company_size'] = companySizeCtrl.text.trim();
        stored['company_description'] = descriptionCtrl.text.trim();
        stored['website'] = websiteCtrl.text.trim();
        stored['industry_category_id'] = selectedIndustryId.value;
        stored['industry_type'] = selectedIndustryCategoryName.value;
        if (result.data != null) {
          final newLogo = result.data!['company_logo']?.toString();
          if (newLogo != null) {
            stored['company_logo'] = newLogo;
            logoUrl.value = newLogo;
          }
        }
        AppPreferences.saveUserData(stored);
        ProfileSync.applyCompanyUpdate(
          companyName: nameCtrl.text.trim(),
          logoUrl: stored['company_logo']?.toString(),
        );
        await ProfileSync.refreshEverywhere(showLoading: false);
        Get.back();
        showSuccess(result.message.isNotEmpty
            ? result.message
            : TKeys.companyProfileUpdated.tr);
      } else {
        showError(result.message);
      }
    } catch (e) {
      handleException(e);
    }
  }

  @override
  void onClose() {
    nameCtrl.dispose();
    mobileCtrl.dispose();
    emailCtrl.dispose();
    addressCtrl.dispose();
    websiteCtrl.dispose();
    descriptionCtrl.dispose();
    companySizeCtrl.dispose();
    super.onClose();
  }
}

// ──────────────────────── Screen ──────────────────────────────────
class EditCompanyScreen extends StatefulWidget {
  const EditCompanyScreen({super.key});

  @override
  State<EditCompanyScreen> createState() => _EditCompanyScreenState();
}

class _EditCompanyScreenState extends State<EditCompanyScreen> {
  late final EditCompanyController ctrl;

  @override
  void initState() {
    super.initState();
    Get.delete<EditCompanyController>(force: true);
    ctrl = Get.put(EditCompanyController());
  }

  @override
  void dispose() {
    Get.delete<EditCompanyController>(force: true);
    super.dispose();
  }

  void _showLogoPickerSheet() {
    showEmployerPhotoSourceSheet(
      context,
      cameraLabel: TKeys.camera.tr,
      galleryLabel: TKeys.gallery.tr,
      onCamera: () => ctrl.pickLogo(ImageSource.camera),
      onGallery: () => ctrl.pickLogo(ImageSource.gallery),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: employerFormAppBar(
        context,
        TKeys.companyProfile.tr,
        IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => AppNavigator.back(),
        ),
      ),
      body: EmployerFormWithSave(
        action: Obx(
          () => AppButton(
            label: TKeys.update.tr,
            isLoading: ctrl.isLoading,
            onPressed: ctrl.saveCompany,
          ),
        ),
        child: Form(
          key: ctrl.formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: EmployerFormScroll(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Company logo ──────────────────────────────
                Center(
                  child: GestureDetector(
                    onTap: _showLogoPickerSheet,
                    child: Stack(
                      children: [
                        Obx(() {
                          final file = ctrl.logoFile;
                          final url = ctrl.logoUrl.value;
                          return CircleAvatar(
                            radius: 44,
                            backgroundColor: Colors.grey.shade200,
                            backgroundImage: file != null
                                ? FileImage(file) as ImageProvider
                                : (url != null && url.isNotEmpty)
                                ? NetworkImage(url)
                                : null,
                            child:
                                (file == null && (url == null || url.isEmpty))
                                ? Icon(
                                    Icons.business,
                                    size: 40,
                                    color: Colors.grey,
                                  )
                                : null,
                          );
                        }),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: Container(
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                            padding: EdgeInsets.all(6),
                            child: Icon(
                              Icons.camera_alt,
                              size: 14,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: 24),

                // ── Company Name ──────────────────────────────
                AppTextField(
                  label: TKeys.companyName.tr,
                  hint: TKeys.companyNameHint.tr,
                  controller: ctrl.nameCtrl,
                  textInputAction: TextInputAction.next,
                  maxLength: 100,
                  validator: Validators.companyName,
                ),
                SizedBox(height: 16),

                // ── Industry Type ─────────────────────────────
                Obx(() {
                  if (ctrl.industriesLoading.value) {
                    return _LoadingDropdown(label: TKeys.industryType.tr);
                  }
                  // Only pass value if it exists in the items list
                  final safeValue =
                      ctrl.industries.any(
                        (e) => e['id'] == ctrl.selectedIndustryId.value,
                      )
                      ? ctrl.selectedIndustryId.value
                      : null;
                  return _DropdownField<int>(
                    label: TKeys.industryType.tr,
                    hint: TKeys.selectIndustry.tr,
                    value: safeValue,
                    items: ctrl.industries
                        .map(
                          (e) => DropdownMenuItem<int>(
                            value: e['id'] as int,
                            child: Text(
                              (e['name'] as String?) ?? '',
                              style: AppTextStyles.inputText,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      ctrl.selectedIndustryId.value = v;
                      final item = ctrl.industries.firstWhereOrNull(
                        (e) => e['id'] == v,
                      );
                      ctrl.selectedIndustryCategoryName.value =
                          (item?['name'] as String?) ?? '';
                      ctrl.formKey.currentState?.validate();
                    },
                    validator: (_) => Validators.industryCategoryId(
                      ctrl.selectedIndustryId.value,
                    ),
                  );
                }),
                SizedBox(height: 16),

                // ── Contact Number ────────────────────────────
                AppTextField(
                  label: TKeys.contactNumber.tr,
                  hint: '00000 00000',
                  controller: ctrl.mobileCtrl,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  prefixText: '+91  ',
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(10),
                  ],
                  validator: Validators.contactNumber,
                ),
                SizedBox(height: 16),

                // ── Email ID ──────────────────────────────────
                AppTextField(
                  label: TKeys.emailId.tr,
                  hint: TKeys.enterEmailAddress.tr,
                  controller: ctrl.emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  validator: Validators.emailRequired,
                ),
                SizedBox(height: 16),

                // ── Company Address ───────────────────────────
                AppTextField(
                  label: TKeys.companyAddress.tr,
                  hint: TKeys.companyAddressHint.tr,
                  controller: ctrl.addressCtrl,
                  textInputAction: TextInputAction.next,
                  maxLines: 2,
                  maxLength: 250,
                  validator: Validators.companyAddress,
                ),
                SizedBox(height: 16),

                // ── Company Size ──────────────────────────────
                AppTextField(
                  label: TKeys.companySize.tr,
                  hint: TKeys.companySizeHint.tr,
                  controller: ctrl.companySizeCtrl,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  maxLength: 50,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9+\-\s]')),
                  ],
                  validator: Validators.companySize,
                ),
                SizedBox(height: 16),

                // ── Description (optional) ────────────────────
                AppTextField(
                  label:
                      '${TKeys.companyDescription.tr} (${TKeys.optional.tr})',
                  hint:
                      '${TKeys.companyDescriptionHint.tr} (${TKeys.optional.tr})',
                  controller: ctrl.descriptionCtrl,
                  textInputAction: TextInputAction.next,
                  maxLines: 4,
                  maxLength: 500,
                  showCounter: true,
                  validator: Validators.companyDescription,
                ),
                SizedBox(height: 16),

                // ── Company Website (optional) ─────────────────
                AppTextField(
                  label: TKeys.companyWebsiteOptional.tr,
                  hint: TKeys.companyWebsiteHint.tr,
                  controller: ctrl.websiteCtrl,
                  keyboardType: TextInputType.url,
                  textInputAction: TextInputAction.done,
                  maxLength: 200,
                  validator: Validators.url,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LoadingDropdown extends StatelessWidget {
  final String label;
  const _LoadingDropdown({required this.label});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTextStyles.inputLabel.copyWith(
            color: theme.brightness == Brightness.light
                ? AppColors.textSecondaryLight
                : AppColors.textSecondaryDark,
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          items: const [],
          onChanged: null,
          decoration: _industryDecoration(TKeys.loading.tr).copyWith(
            suffixIcon: Padding(
              padding: EdgeInsets.all(14),
              child: SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation(AppColors.primary),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ─── Reusable dropdown matching AppTextField style ─────────────────
class _DropdownField<T> extends StatelessWidget {
  final String label;
  final String hint;
  final T? value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;
  final FormFieldValidator<T>? validator;

  const _DropdownField({
    required this.label,
    required this.hint,
    required this.value,
    required this.items,
    this.onChanged,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTextStyles.inputLabel.copyWith(
            color: theme.brightness == Brightness.light
                ? AppColors.textSecondaryLight
                : AppColors.textSecondaryDark,
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<T>(
          initialValue: value,
          items: items,
          onChanged: onChanged,
          validator: validator,
          isExpanded: true,
          itemHeight: null,
          icon: Icon(
            Icons.keyboard_arrow_down_rounded,
            color: theme.brightness == Brightness.light
                ? AppColors.textSecondaryLight
                : AppColors.textSecondaryDark,
          ),
          style: AppTextStyles.inputText.copyWith(
            color: theme.brightness == Brightness.light
                ? AppColors.textPrimaryLight
                : AppColors.textPrimaryDark,
          ),
          decoration: _industryDecoration(hint),
        ),
      ],
    );
  }
}

InputDecoration _industryDecoration(String hint) {
  OutlineInputBorder border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(AppSizes.fieldRadius),
    borderSide: BorderSide(color: color),
  );

  return InputDecoration(
    hintText: hint,
    hintStyle: AppTextStyles.inputHint.copyWith(color: AppColors.textHintLight),
    errorStyle: AppTextStyles.inputError.copyWith(color: AppColors.error),
    errorMaxLines: 3,
    filled: true,
    fillColor: AppColors.cardLight,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    border: border(AppColors.borderLight),
    enabledBorder: border(AppColors.borderLight),
    disabledBorder: border(AppColors.borderLight),
    focusedBorder: border(AppColors.secondary),
    errorBorder: border(AppColors.error),
    focusedErrorBorder: border(AppColors.error),
  );
}
