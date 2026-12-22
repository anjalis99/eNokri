// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
// import 'package:flutter_screenutil/flutter_screenutil.dart';
// import 'package:get/get.dart';
// import '../create_job_controller.dart';
// import '../../../theme/app_colors.dart';
// import '../../../theme/app_text_styles.dart';
// import '../../../widgets/common_button.dart';
//
// class CreateJobScreen extends GetView<CreateJobController> {
//   const CreateJobScreen({super.key});
//
//   @override
//   Widget build(BuildContext context) {
//     return SafeArea(
//       top: false,
//       bottom: true,
//       child: Scaffold(
//         backgroundColor: Colors.white,
//         appBar: AppBar(
//           backgroundColor: Colors.white,
//           elevation: 0,
//           surfaceTintColor: Colors.transparent,
//           leading: GestureDetector(
//             onTap: () => Get.back(),
//             child: Icon(
//               Icons.arrow_back_ios_new_rounded,
//               size: 20.sp,
//               color: AppColors.textPrimaryLight,
//             ),
//           ),
//           title: Text(
//             controller.isEditMode ? 'Edit Job' : 'Create Job',
//             style: AppTextStyles.heading4.copyWith(
//               color: AppColors.textPrimaryLight,
//             ),
//           ),
//           centerTitle: true,
//         ),
//         body: Obx(
//           () =>
//               controller.isPrefilling.value
//                   ? const Center(
//                     child: CircularProgressIndicator(color: AppColors.primary),
//                   )
//                   : Form(
//                     key: controller.formKey,
//                     child: SingleChildScrollView(
//                       padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 32.h),
//                       child: _buildFormFields(context),
//                     ),
//                   ),
//         ),
//       ),
//     );
//   }
//
//   Widget _buildFormFields(BuildContext context) {
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         // ── Job Title ─────────────────────────────────────
//         _FieldLabel('Job title', required: true),
//         _textField(
//           controller: controller.titleCtrl,
//           hint: 'Enter Job Title',
//           validator:
//               (v) =>
//                   (v == null || v.trim().isEmpty)
//                       ? 'Job title is required'
//                       : null,
//         ),
//         _gap(),
//         // ── Job Description ───────────────────────────────
//         _FieldLabel('Job description', required: true),
//         _textField(
//           controller: controller.descriptionCtrl,
//           hint: 'Describe the role...',
//           maxLines: 5,
//           validator:
//               (v) =>
//                   (v == null || v.trim().isEmpty)
//                       ? 'Description is required'
//                       : null,
//         ),
//         _gap(),
//         // ── Required Skills ───────────────────────────────
//         _FieldLabel('Required skills', required: true),
//         _textField(
//           controller: controller.skillsCtrl,
//           hint: 'Enter required skills',
//           maxLines: 3,
//           validator:
//               (v) =>
//                   (v == null || v.trim().isEmpty)
//                       ? 'Required skills is required'
//                       : null,
//         ),
//         SizedBox(height: 6.h),
//         Text(
//           'How to enter skills',
//           style: TextStyle(
//             fontSize: 12.sp,
//             fontWeight: FontWeight.w600,
//             color: AppColors.textSecondaryLight,
//           ),
//         ),
//         SizedBox(height: 2.h),
//         Text.rich(
//           TextSpan(
//             text: 'Separate each skill with a ',
//             style: TextStyle(
//               fontSize: 12.sp,
//               color: AppColors.textSecondaryLight,
//             ),
//             children: [
//               TextSpan(
//                 text: 'comma (,)',
//                 style: TextStyle(
//                   fontWeight: FontWeight.w600,
//                   color: AppColors.textPrimaryLight,
//                 ),
//               ),
//               // const TextSpan(text: '. Example: Laravel, '),
//               // TextSpan(
//               //   text: 'PHP',
//               //   style: TextStyle(
//               //     fontWeight: FontWeight.w600,
//               //     color: AppColors.primary,
//               //   ),
//               // ),
//               // const TextSpan(text: ', MySQL, REST API.'),
//             ],
//           ),
//         ),
//         _gap(),
//         // ── Experience + Salary (side by side) ────────────
//         Row(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Expanded(
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   _FieldLabel('Experience required', required: true),
//                   _textField(
//                     controller: controller.experienceCtrl,
//                     hint: 'e.g. 3-5 Years, 1-3, 2+ Years',
//                     validator:
//                         (v) =>
//                             (v == null || v.trim().isEmpty)
//                                 ? 'Experience is required'
//                                 : null,
//                   ),
//                 ],
//               ),
//             ),
//             SizedBox(width: 16.w),
//             Expanded(
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   _FieldLabel('Salary range (₹ / month)', required: true),
//                   Row(
//                     children: [
//                       Expanded(
//                         child: _textField(
//                           controller: controller.salaryMinCtrl,
//                           hint: 'Min',
//                           keyboardType: TextInputType.number,
//                           inputFormatters: [
//                             FilteringTextInputFormatter.digitsOnly,
//                           ],
//                           onChanged:
//                               (_) =>
//                                   controller.formKey.currentState?.validate(),
//                           validator: (v) {
//                             if (v == null || v.trim().isEmpty) {
//                               return 'Min required';
//                             }
//                             final min = int.tryParse(v.trim());
//                             final max = int.tryParse(
//                               controller.salaryMaxCtrl.text.trim(),
//                             );
//                             if (min != null && max != null && max <= min) {
//                               return 'Must be less than max';
//                             }
//                             return null;
//                           },
//                         ),
//                       ),
//                       SizedBox(width: 8.w),
//                       Expanded(
//                         child: _textField(
//                           controller: controller.salaryMaxCtrl,
//                           hint: 'Max',
//                           keyboardType: TextInputType.number,
//                           inputFormatters: [
//                             FilteringTextInputFormatter.digitsOnly,
//                           ],
//                           onChanged:
//                               (_) =>
//                                   controller.formKey.currentState?.validate(),
//                           validator: (v) {
//                             if (v == null || v.trim().isEmpty) {
//                               return 'Max required';
//                             }
//                             final max = int.tryParse(v.trim());
//                             final min = int.tryParse(
//                               controller.salaryMinCtrl.text.trim(),
//                             );
//                             if (min != null && max != null && max <= min) {
//                               return 'Must be greater than min';
//                             }
//                             return null;
//                           },
//                         ),
//                       ),
//                     ],
//                   ),
//                 ],
//               ),
//             ),
//           ],
//         ),
//         _gap(),
//         // ── Job Type + Target Audience (side by side) ─────
//         Row(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Expanded(
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   _FieldLabel('Job type', required: true),
//                   Obx(
//                     () => _DropdownTile(
//                       hint: 'Full Time',
//                       value: _jobTypeLabel(controller.selectedJobType.value),
//                       onTap: () => _showJobTypeSheet(context),
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//             SizedBox(width: 16.w),
//             Expanded(
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   _FieldLabel('Target audience', required: true),
//                   Obx(
//                     () => _DropdownTile(
//                       hint: 'Select audience',
//                       value: _audienceLabel(
//                         controller.selectedTargetUserType.value,
//                       ),
//                       onTap: () => _showAudienceSheet(context),
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//           ],
//         ),
//         _gap(),
//         // ── Number of Openings ────────────────────────────
//         _FieldLabel('Number of openings', required: true),
//         _textField(
//           controller: controller.openingsCtrl,
//           hint: '1',
//           keyboardType: TextInputType.number,
//           inputFormatters: [
//             FilteringTextInputFormatter.digitsOnly,
//             LengthLimitingTextInputFormatter(3),
//           ],
//           validator: (v) {
//             if (v == null || v.trim().isEmpty) {
//               return 'Number of openings is required';
//             }
//             if ((int.tryParse(v.trim()) ?? 0) < 1) {
//               return 'Enter a valid number';
//             }
//             return null;
//           },
//         ),
//         SizedBox(height: 24.h),
//         // ── LOCATION ──────────────────────────────────────
//         _SectionHeader('LOCATION'),
//         SizedBox(height: 16.h),
//         Row(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Expanded(
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   _FieldLabel('State', required: true),
//                   Obx(
//                     () => _DropdownTile(
//                       hint: 'Select state',
//                       value:
//                           controller.selectedState.value != null
//                               ? controller.selectedState.value!['name']
//                                   as String
//                               : null,
//                       isLoading: controller.isLoadingStates.value,
//                       onTap:
//                           () => _showSearchSheet(
//                             context,
//                             title: 'Select State',
//                             items: controller.states,
//                             displayLabel: (s) => s['name'] as String? ?? '',
//                             onSelected: controller.onStateSelected,
//                           ),
//                     ),
//                   ),
//                   Obx(
//                     () =>
//                         controller.submitted.value &&
//                                 controller.selectedState.value == null
//                             ? _validationText('State is required')
//                             : const SizedBox.shrink(),
//                   ),
//                 ],
//               ),
//             ),
//             SizedBox(width: 16.w),
//             Expanded(
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   _FieldLabel('City', required: true),
//                   Obx(
//                     () => _DropdownTile(
//                       hint: 'Select city',
//                       value:
//                           controller.selectedCity.value != null
//                               ? controller.selectedCity.value!['name'] as String
//                               : null,
//                       isLoading: controller.isLoadingCities.value,
//                       onTap: () {
//                         if (controller.selectedState.value == null) {
//                           controller.showError('Select a state first');
//                           return;
//                         }
//                         _showSearchSheet(
//                           context,
//                           title: 'Select City',
//                           items: controller.cities,
//                           displayLabel: (c) => c['name'] as String? ?? '',
//                           onSelected: (c) => controller.selectedCity.value = c,
//                         );
//                       },
//                     ),
//                   ),
//                   Obx(
//                     () =>
//                         controller.submitted.value &&
//                                 controller.selectedCity.value == null
//                             ? _validationText('City is required')
//                             : const SizedBox.shrink(),
//                   ),
//                 ],
//               ),
//             ),
//           ],
//         ),
//         _gap(),
//         _FieldLabel('Job location', required: true),
//         _textField(
//           controller: controller.locationCtrl,
//           hint: 'e.g. Vijay Nagar, Indore',
//           validator:
//               (v) =>
//                   (v == null || v.trim().isEmpty)
//                       ? 'Job location is required'
//                       : null,
//         ),
//         SizedBox(height: 24.h),
//         // ── APPLICATION DEADLINE ──────────────────────────
//         _SectionHeader('APPLICATION DEADLINE'),
//         SizedBox(height: 16.h),
//         _FieldLabel('Last date to apply', required: false),
//         SizedBox(height: 6.h),
//         Obx(
//           () => _DateTimeTile(
//             text: controller.formattedDate,
//             hint: 'mm/dd/yyyy',
//             icon: Icons.calendar_today_outlined,
//             onTap: () => controller.pickDate(context),
//           ),
//         ),
//         SizedBox(height: 24.h),
//         // ── PUBLISHING (ADMIN) ────────────────────────────
//         // _SectionHeader('PUBLISHING (ADMIN)'),
//         // SizedBox(height: 16.h),
//         // _FieldLabel('Status', required: false),
//         // Obx(
//         //   () => _DropdownTile(
//         //     hint: 'Select status',
//         //     value: _statusLabel(controller.selectedStatus.value),
//         //     onTap: () => _showStatusSheet(context),
//         //   ),
//         // ),
//         // SizedBox(height: 32.h),
//         // ── Buttons ───────────────────────────────────────
//         Row(
//           children: [
//             // Expanded(
//             //   child: TextButton(
//             //     onPressed: () => Get.back(),
//             //     style: TextButton.styleFrom(
//             //       padding: EdgeInsets.symmetric(vertical: 14.h),
//             //       shape: RoundedRectangleBorder(
//             //         borderRadius: BorderRadius.circular(8.r),
//             //       ),
//             //     ),
//             //     child: Text(
//             //       'Cancel',
//             //       style: TextStyle(
//             //         fontSize: 15.sp,
//             //         fontWeight: FontWeight.w500,
//             //         color: AppColors.textSecondaryLight,
//             //       ),
//             //     ),
//             //   ),
//             // ),
//             SizedBox(width: 12.w),
//             Expanded(
//               child: Obx(
//                 () => ElevatedButton.icon(
//                   onPressed: controller.isLoading ? null : _onSubmit,
//                   style: ElevatedButton.styleFrom(
//                     backgroundColor: AppColors.primary,
//                     foregroundColor: Colors.white,
//                     disabledBackgroundColor: AppColors.primary.withOpacity(0.6),
//                     padding: EdgeInsets.symmetric(vertical: 14.h),
//                     shape: RoundedRectangleBorder(
//                       borderRadius: BorderRadius.circular(8.r),
//                     ),
//                     elevation: 0,
//                   ),
//                   icon:
//                       controller.isLoading
//                           ? SizedBox(
//                             width: 16.w,
//                             height: 16.w,
//                             child: const CircularProgressIndicator(
//                               strokeWidth: 2,
//                               color: Colors.white,
//                             ),
//                           )
//                           : Icon(Icons.check_rounded, size: 18.sp),
//                   label: Text(
//                     controller.isEditMode ? 'Update Job' : 'Create Job',
//                     style: TextStyle(
//                       fontSize: 15.sp,
//                       fontWeight: FontWeight.w600,
//                     ),
//                   ),
//                 ),
//               ),
//             ),
//           ],
//         ),
//       ],
//     );
//   }
//
//   void _onSubmit() {
//     // Force validate state/city FormField triggers via _validateStateCity
//     controller.submit();
//   }
//
//   Widget _gap() => SizedBox(height: 20.h);
//
//   Widget _FieldLabel(String label, {bool required = true}) {
//     return Padding(
//       padding: EdgeInsets.only(bottom: 6.h),
//       child: Text.rich(
//         TextSpan(
//           text: label,
//           style: TextStyle(
//             fontSize: 13.sp,
//             fontWeight: FontWeight.w500,
//             color: AppColors.textPrimaryLight,
//           ),
//           children:
//               required
//                   ? [
//                     TextSpan(
//                       text: ' *',
//                       style: TextStyle(
//                         color: AppColors.error,
//                         fontWeight: FontWeight.w600,
//                       ),
//                     ),
//                   ]
//                   : null,
//         ),
//       ),
//     );
//   }
//
//   Widget _validationText(String msg) => Padding(
//     padding: EdgeInsets.only(top: 4.h),
//     child: Text(msg, style: TextStyle(fontSize: 11.sp, color: AppColors.error)),
//   );
//
//   Widget _textField({
//     required TextEditingController controller,
//     required String hint,
//     int maxLines = 1,
//     TextInputType? keyboardType,
//     List<TextInputFormatter>? inputFormatters,
//     String? Function(String?)? validator,
//     ValueChanged<String>? onChanged,
//   }) {
//     return TextFormField(
//       controller: controller,
//       maxLines: maxLines,
//       keyboardType: keyboardType,
//       inputFormatters: inputFormatters,
//       validator: validator,
//       onChanged: onChanged,
//       style: TextStyle(fontSize: 14.sp, color: AppColors.textPrimaryLight),
//       decoration: InputDecoration(
//         hintText: hint,
//         hintStyle: TextStyle(fontSize: 14.sp, color: AppColors.textHintLight),
//         isDense: true,
//         contentPadding: EdgeInsets.symmetric(vertical: 10.h),
//         border: UnderlineInputBorder(
//           borderSide: BorderSide(color: AppColors.borderLight),
//         ),
//         enabledBorder: UnderlineInputBorder(
//           borderSide: BorderSide(color: AppColors.borderLight),
//         ),
//         focusedBorder: UnderlineInputBorder(
//           borderSide: BorderSide(color: AppColors.primary, width: 1.5),
//         ),
//         errorBorder: UnderlineInputBorder(
//           borderSide: BorderSide(color: AppColors.error),
//         ),
//         focusedErrorBorder: UnderlineInputBorder(
//           borderSide: BorderSide(color: AppColors.error, width: 1.5),
//         ),
//         errorStyle: TextStyle(fontSize: 11.sp, color: AppColors.error),
//       ),
//     );
//   }
//
//   void _showSearchSheet<T>(
//     BuildContext context, {
//     required String title,
//     required List<T> items,
//     required String Function(T) displayLabel,
//     required void Function(T) onSelected,
//   }) {
//     showModalBottomSheet(
//       context: context,
//       isScrollControlled: true,
//       backgroundColor: Colors.white,
//       shape: RoundedRectangleBorder(
//         borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
//       ),
//       builder:
//           (_) => SafeArea(
//             top: false,
//             child: _SearchSheet<T>(
//               title: title,
//               items: items,
//               displayLabel: displayLabel,
//               onSelected: (item) {
//                 onSelected(item);
//                 Navigator.pop(context);
//               },
//             ),
//           ),
//     );
//   }
//
//   void _showJobTypeSheet(BuildContext context) {
//     _showOptionsSheet(
//       context,
//       title: 'Select Job Type',
//       options: const [
//         MapEntry('full_time', 'Full Time'),
//         MapEntry('part_time', 'Part Time'),
//         MapEntry('contract', 'Contract'),
//       ],
//       currentValue: controller.selectedJobType.value,
//       onSelected: controller.setJobType,
//     );
//   }
//
//   void _showAudienceSheet(BuildContext context) {
//     _showOptionsSheet(
//       context,
//       title: 'Select Target Audience',
//       options: const [
//         MapEntry('both', 'Educated & uneducated'),
//         MapEntry('educated', 'Educated'),
//         MapEntry('uneducated', 'Uneducated'),
//       ],
//       currentValue: controller.selectedTargetUserType.value,
//       onSelected: (v) => controller.selectedTargetUserType.value = v,
//     );
//   }
//
//   void _showStatusSheet(BuildContext context) {
//     _showOptionsSheet(
//       context,
//       title: 'Select Status',
//       options: const [MapEntry('draft', 'Draft'), MapEntry('active', 'Active')],
//       currentValue: controller.selectedStatus.value,
//       onSelected: (v) => controller.selectedStatus.value = v,
//     );
//   }
//
//   void _showOptionsSheet(
//     BuildContext context, {
//     required String title,
//     required List<MapEntry<String, String>> options,
//     required String currentValue,
//     required ValueChanged<String> onSelected,
//   }) {
//     showModalBottomSheet(
//       context: context,
//       backgroundColor: Colors.white,
//       shape: RoundedRectangleBorder(
//         borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
//       ),
//       builder:
//           (_) => SafeArea(
//             top: false,
//             child: Padding(
//               padding: EdgeInsets.fromLTRB(20.w, 14.h, 20.w, 20.h),
//               child: Column(
//                 mainAxisSize: MainAxisSize.min,
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   Center(
//                     child: Container(
//                       width: 36.w,
//                       height: 4.h,
//                       decoration: BoxDecoration(
//                         color: AppColors.borderLight,
//                         borderRadius: BorderRadius.circular(2.r),
//                       ),
//                     ),
//                   ),
//                   SizedBox(height: 14.h),
//                   Text(
//                     title,
//                     style: TextStyle(
//                       fontSize: 16.sp,
//                       fontWeight: FontWeight.w600,
//                       color: AppColors.textPrimaryLight,
//                     ),
//                   ),
//                   SizedBox(height: 8.h),
//                   ...options.map(
//                     (e) => ListTile(
//                       contentPadding: EdgeInsets.symmetric(
//                         horizontal: 4.w,
//                         vertical: 2.h,
//                       ),
//                       title: Text(
//                         e.value,
//                         style: TextStyle(
//                           fontSize: 14.sp,
//                           color: AppColors.textPrimaryLight,
//                         ),
//                       ),
//                       trailing:
//                           currentValue == e.key
//                               ? Icon(
//                                 Icons.check_rounded,
//                                 color: AppColors.primary,
//                                 size: 18.sp,
//                               )
//                               : null,
//                       onTap: () {
//                         onSelected(e.key);
//                         Navigator.pop(context);
//                       },
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//           ),
//     );
//   }
//
//   static String _jobTypeLabel(String v) {
//     const map = {
//       'full_time': 'Full Time',
//       'part_time': 'Part Time',
//       'contract': 'Contract',
//     };
//     return map[v] ?? v;
//   }
//
//   static String _audienceLabel(String v) {
//     const map = {
//       'both': 'Educated & uneducated',
//       'educated': 'Educated',
//       'uneducated': 'Uneducated',
//     };
//     return map[v] ?? v;
//   }
//
//   static String _statusLabel(String v) {
//     const map = {
//       'draft': 'Draft',
//       'active': 'Active',
//       'inactive': 'Inactive',
//       'paused': 'Paused',
//       'closed': 'Closed',
//     };
//     return map[v] ?? v;
//   }
// }
//
// // ─── Field Label ─────────────────────────────────────────────────────────────
//
// // Extracted as standalone widget for reuse
// class _FieldLabel extends StatelessWidget {
//   final String label;
//   final bool required;
//   const _FieldLabel(this.label, {this.required = true});
//
//   @override
//   Widget build(BuildContext context) {
//     return Padding(
//       padding: EdgeInsets.only(bottom: 6.h),
//       child: Text.rich(
//         TextSpan(
//           text: label,
//           style: TextStyle(
//             fontSize: 13.sp,
//             fontWeight: FontWeight.w500,
//             color: AppColors.textPrimaryLight,
//           ),
//           children:
//               required
//                   ? [
//                     TextSpan(
//                       text: ' *',
//                       style: TextStyle(
//                         color: AppColors.error,
//                         fontWeight: FontWeight.w600,
//                       ),
//                     ),
//                   ]
//                   : null,
//         ),
//       ),
//     );
//   }
// }
//
// // ─── Salary Range Field ───────────────────────────────────────────────────────
//
// class _SalaryRangeField extends StatelessWidget {
//   final CreateJobController controller;
//   const _SalaryRangeField({required this.controller});
//
//   @override
//   Widget build(BuildContext context) {
//     return Column(
//       children: [
//         Obx(
//           () => GestureDetector(
//             onTap: controller.toggleSalaryFields,
//             child: Container(
//               padding: EdgeInsets.symmetric(vertical: 10.h),
//               decoration: BoxDecoration(
//                 border: Border(
//                   bottom: BorderSide(color: AppColors.borderLight),
//                 ),
//               ),
//               child: Row(
//                 children: [
//                   Text(
//                     _salaryDisplay(),
//                     style: TextStyle(
//                       fontSize: 14.sp,
//                       color:
//                           _salaryDisplay() == 'Select'
//                               ? AppColors.textHintLight
//                               : AppColors.textPrimaryLight,
//                     ),
//                   ),
//                   const Spacer(),
//                   Icon(
//                     controller.showSalaryFields.value
//                         ? Icons.keyboard_arrow_up_rounded
//                         : Icons.keyboard_arrow_down_rounded,
//                     size: 20.sp,
//                     color: AppColors.textSecondaryLight,
//                   ),
//                 ],
//               ),
//             ),
//           ),
//         ),
//         Obx(
//           () =>
//               controller.showSalaryFields.value
//                   ? Padding(
//                     padding: EdgeInsets.only(top: 14.h),
//                     child: Row(
//                       children: [
//                         Expanded(
//                           child: Column(
//                             crossAxisAlignment: CrossAxisAlignment.start,
//                             children: [
//                               _FieldLabel('Min Salary', required: false),
//                               TextFormField(
//                                 controller: controller.salaryMinCtrl,
//                                 keyboardType: TextInputType.number,
//                                 inputFormatters: [
//                                   FilteringTextInputFormatter.digitsOnly,
//                                 ],
//                                 style: TextStyle(
//                                   fontSize: 14.sp,
//                                   color: AppColors.textPrimaryLight,
//                                 ),
//                                 decoration: _underlineDecoration('e.g. 30000'),
//                                 validator: (v) {
//                                   if (controller.showSalaryFields.value &&
//                                       (v == null || v.trim().isEmpty)) {
//                                     return 'Required';
//                                   }
//                                   return null;
//                                 },
//                               ),
//                             ],
//                           ),
//                         ),
//                         SizedBox(width: 16.w),
//                         Expanded(
//                           child: Column(
//                             crossAxisAlignment: CrossAxisAlignment.start,
//                             children: [
//                               _FieldLabel('Max Salary', required: false),
//                               TextFormField(
//                                 controller: controller.salaryMaxCtrl,
//                                 keyboardType: TextInputType.number,
//                                 inputFormatters: [
//                                   FilteringTextInputFormatter.digitsOnly,
//                                 ],
//                                 style: TextStyle(
//                                   fontSize: 14.sp,
//                                   color: AppColors.textPrimaryLight,
//                                 ),
//                                 decoration: _underlineDecoration('e.g. 60000'),
//                                 validator: (v) {
//                                   if (controller.showSalaryFields.value &&
//                                       (v == null || v.trim().isEmpty)) {
//                                     return 'Required';
//                                   }
//                                   return null;
//                                 },
//                               ),
//                             ],
//                           ),
//                         ),
//                       ],
//                     ),
//                   )
//                   : const SizedBox.shrink(),
//         ),
//       ],
//     );
//   }
//
//   String _salaryDisplay() {
//     final min = controller.salaryMinCtrl.text.trim();
//     final max = controller.salaryMaxCtrl.text.trim();
//     if (min.isNotEmpty && max.isNotEmpty) return '$min - $max';
//     if (min.isNotEmpty) return 'Min: $min';
//     if (max.isNotEmpty) return 'Max: $max';
//     return 'Select';
//   }
//
//   InputDecoration _underlineDecoration(String hint) {
//     return InputDecoration(
//       hintText: hint,
//       hintStyle: TextStyle(fontSize: 14.sp, color: AppColors.textHintLight),
//       isDense: true,
//       contentPadding: EdgeInsets.symmetric(vertical: 10.h),
//       border: UnderlineInputBorder(
//         borderSide: BorderSide(color: AppColors.borderLight),
//       ),
//       enabledBorder: UnderlineInputBorder(
//         borderSide: BorderSide(color: AppColors.borderLight),
//       ),
//       focusedBorder: UnderlineInputBorder(
//         borderSide: BorderSide(color: AppColors.primary, width: 1.5),
//       ),
//       errorBorder: UnderlineInputBorder(
//         borderSide: BorderSide(color: AppColors.error),
//       ),
//       focusedErrorBorder: UnderlineInputBorder(
//         borderSide: BorderSide(color: AppColors.error, width: 1.5),
//       ),
//     );
//   }
// }
//
// // ─── Dropdown tile (underline style) ─────────────────────────────────────────
//
// class _DropdownTile extends StatelessWidget {
//   final String hint;
//   final String? value;
//   final bool isLoading;
//   final VoidCallback onTap;
//
//   const _DropdownTile({
//     required this.hint,
//     this.value,
//     this.isLoading = false,
//     required this.onTap,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     return GestureDetector(
//       onTap: onTap,
//       child: Container(
//         padding: EdgeInsets.symmetric(vertical: 10.h),
//         decoration: BoxDecoration(
//           border: Border(bottom: BorderSide(color: AppColors.borderLight)),
//         ),
//         child: Row(
//           children: [
//             Expanded(
//               child: Text(
//                 value ?? hint,
//                 style: TextStyle(
//                   fontSize: 14.sp,
//                   color:
//                       value != null
//                           ? AppColors.textPrimaryLight
//                           : AppColors.textHintLight,
//                 ),
//               ),
//             ),
//             if (isLoading)
//               SizedBox(
//                 width: 14.w,
//                 height: 14.w,
//                 child: CircularProgressIndicator(
//                   strokeWidth: 1.5,
//                   color: AppColors.primary,
//                 ),
//               )
//             else
//               Icon(
//                 Icons.keyboard_arrow_down_rounded,
//                 size: 20.sp,
//                 color: AppColors.textSecondaryLight,
//               ),
//           ],
//         ),
//       ),
//     );
//   }
// }
//
// // ─── Job Type Toggle ──────────────────────────────────────────────────────────
//
// class _JobTypeToggle extends StatelessWidget {
//   final String selected;
//   final void Function(String) onChanged;
//   const _JobTypeToggle({required this.selected, required this.onChanged});
//
//   @override
//   Widget build(BuildContext context) {
//     const types = [
//       ('full_time', 'Full Time'),
//       ('part_time', 'Part Time'),
//       ('contract', 'Contract'),
//     ];
//     return Row(
//       children: List.generate(types.length, (i) {
//         final (value, label) = types[i];
//         final isActive = selected == value;
//         return Expanded(
//           child: GestureDetector(
//             onTap: () => onChanged(value),
//             child: Container(
//               margin: EdgeInsets.only(right: i < types.length - 1 ? 8.w : 0),
//               padding: EdgeInsets.symmetric(vertical: 10.h),
//               decoration: BoxDecoration(
//                 color: isActive ? AppColors.primary : Colors.white,
//                 borderRadius: BorderRadius.circular(6.r),
//                 border: Border.all(
//                   color: isActive ? AppColors.primary : AppColors.borderLight,
//                 ),
//               ),
//               alignment: Alignment.center,
//               child: Text(
//                 label,
//                 style: TextStyle(
//                   fontSize: 13.sp,
//                   fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
//                   color: isActive ? Colors.white : AppColors.textSecondaryLight,
//                 ),
//               ),
//             ),
//           ),
//         );
//       }),
//     );
//   }
// }
//
// // ─── Date/Time tile ───────────────────────────────────────────────────────────
//
// class _DateTimeTile extends StatelessWidget {
//   final String text;
//   final String hint;
//   final IconData icon;
//   final VoidCallback onTap;
//
//   const _DateTimeTile({
//     required this.text,
//     required this.hint,
//     required this.icon,
//     required this.onTap,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     final isEmpty = text.isEmpty;
//     return GestureDetector(
//       onTap: onTap,
//       child: Container(
//         padding: EdgeInsets.symmetric(vertical: 10.h, horizontal: 12.w),
//         decoration: BoxDecoration(
//           color: AppColors.surfaceLight,
//           borderRadius: BorderRadius.circular(8.r),
//           border: Border.all(color: AppColors.borderLight),
//         ),
//         child: Row(
//           children: [
//             Icon(icon, size: 16.sp, color: AppColors.textSecondaryLight),
//             SizedBox(width: 6.w),
//             Expanded(
//               child: Text(
//                 isEmpty ? hint : text,
//                 style: TextStyle(
//                   fontSize: 13.sp,
//                   color:
//                       isEmpty
//                           ? AppColors.textHintLight
//                           : AppColors.textPrimaryLight,
//                 ),
//                 overflow: TextOverflow.ellipsis,
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }
//
// // ─── Search bottom sheet ──────────────────────────────────────────────────────
//
// class _SearchSheet<T> extends StatefulWidget {
//   final String title;
//   final List<T> items;
//   final String Function(T) displayLabel;
//   final void Function(T) onSelected;
//
//   const _SearchSheet({
//     required this.title,
//     required this.items,
//     required this.displayLabel,
//     required this.onSelected,
//   });
//
//   @override
//   State<_SearchSheet<T>> createState() => _SearchSheetState<T>();
// }
//
// class _SearchSheetState<T> extends State<_SearchSheet<T>> {
//   final _ctrl = TextEditingController();
//   late List<T> _filtered;
//
//   @override
//   void initState() {
//     super.initState();
//     _filtered = List.from(widget.items);
//     _ctrl.addListener(_filter);
//   }
//
//   void _filter() {
//     final q = _ctrl.text.toLowerCase();
//     setState(() {
//       _filtered =
//           widget.items
//               .where((e) => widget.displayLabel(e).toLowerCase().contains(q))
//               .toList();
//     });
//   }
//
//   @override
//   void dispose() {
//     _ctrl.removeListener(_filter);
//     _ctrl.dispose();
//     super.dispose();
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Padding(
//       padding: EdgeInsets.only(
//         bottom: MediaQuery.of(context).viewInsets.bottom,
//       ),
//       child: Container(
//         constraints: BoxConstraints(
//           maxHeight: MediaQuery.of(context).size.height * 0.65,
//         ),
//         padding: EdgeInsets.fromLTRB(20.w, 14.h, 20.w, 0),
//         child: Column(
//           mainAxisSize: MainAxisSize.min,
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Center(
//               child: Container(
//                 width: 36.w,
//                 height: 4.h,
//                 decoration: BoxDecoration(
//                   color: AppColors.borderLight,
//                   borderRadius: BorderRadius.circular(2.r),
//                 ),
//               ),
//             ),
//             SizedBox(height: 14.h),
//             Text(
//               widget.title,
//               style: TextStyle(
//                 fontSize: 16.sp,
//                 fontWeight: FontWeight.w600,
//                 color: AppColors.textPrimaryLight,
//               ),
//             ),
//             SizedBox(height: 12.h),
//             TextField(
//               controller: _ctrl,
//               autofocus: true,
//               style: TextStyle(
//                 fontSize: 14.sp,
//                 color: AppColors.textPrimaryLight,
//               ),
//               decoration: InputDecoration(
//                 hintText: 'Search...',
//                 hintStyle: TextStyle(
//                   fontSize: 14.sp,
//                   color: AppColors.textHintLight,
//                 ),
//                 prefixIcon: Icon(
//                   Icons.search_rounded,
//                   size: 20.sp,
//                   color: AppColors.textSecondaryLight,
//                 ),
//                 contentPadding: EdgeInsets.symmetric(
//                   horizontal: 12.w,
//                   vertical: 10.h,
//                 ),
//                 filled: true,
//                 fillColor: AppColors.surfaceLight,
//                 border: OutlineInputBorder(
//                   borderRadius: BorderRadius.circular(10.r),
//                   borderSide: BorderSide(color: AppColors.borderLight),
//                 ),
//                 enabledBorder: OutlineInputBorder(
//                   borderRadius: BorderRadius.circular(10.r),
//                   borderSide: BorderSide(color: AppColors.borderLight),
//                 ),
//                 focusedBorder: OutlineInputBorder(
//                   borderRadius: BorderRadius.circular(10.r),
//                   borderSide: BorderSide(color: AppColors.primary, width: 1.5),
//                 ),
//               ),
//             ),
//             SizedBox(height: 8.h),
//             Flexible(
//               child:
//                   _filtered.isEmpty
//                       ? Padding(
//                         padding: EdgeInsets.symmetric(vertical: 24.h),
//                         child: Center(
//                           child: Text(
//                             'No results found',
//                             style: TextStyle(
//                               fontSize: 14.sp,
//                               color: AppColors.textSecondaryLight,
//                             ),
//                           ),
//                         ),
//                       )
//                       : ListView.separated(
//                         shrinkWrap: true,
//                         itemCount: _filtered.length,
//                         separatorBuilder:
//                             (_, __) => Divider(
//                               color: AppColors.dividerLight,
//                               height: 1,
//                             ),
//                         itemBuilder: (_, i) {
//                           final item = _filtered[i];
//                           return ListTile(
//                             contentPadding: EdgeInsets.symmetric(
//                               horizontal: 4.w,
//                               vertical: 2.h,
//                             ),
//                             title: Text(
//                               widget.displayLabel(item),
//                               style: TextStyle(
//                                 fontSize: 14.sp,
//                                 color: AppColors.textPrimaryLight,
//                               ),
//                             ),
//                             onTap: () => widget.onSelected(item),
//                           );
//                         },
//                       ),
//             ),
//             SizedBox(height: 8.h),
//           ],
//         ),
//       ),
//     );
//   }
// }
//
// // ─── Section Header ───────────────────────────────────────────────────────────
//
// class _SectionHeader extends StatelessWidget {
//   final String title;
//   const _SectionHeader(this.title);
//
//   @override
//   Widget build(BuildContext context) {
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Divider(color: AppColors.borderLight, height: 1),
//         SizedBox(height: 12.h),
//         Text(
//           title,
//           style: TextStyle(
//             fontSize: 11.sp,
//             fontWeight: FontWeight.w700,
//             color: AppColors.textSecondaryLight,
//             letterSpacing: 0.6,
//           ),
//         ),
//       ],
//     );
//   }
// }

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../create_job_controller.dart';
import '../../../localization/translation_keys.dart';
import '../../../models/job_model.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../../utils/helpers.dart';
import '../../../utils/app_navigator.dart';
import '../../../widgets/city_locality_picker.dart';
import '../../../widgets/common_button.dart';

class CreateJobScreen extends StatefulWidget {
  const CreateJobScreen({super.key});

  @override
  State<CreateJobScreen> createState() => _CreateJobScreenState();
}

class _CreateJobScreenState extends State<CreateJobScreen> {
  CreateJobController get controller => Get.find<CreateJobController>();

  bool _pickerIsOpen = false;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      bottom: true,
      child: Scaffold(
        backgroundColor: AppColors.screenBackground,
        appBar: AppBar(
          backgroundColor: AppColors.cardLight,
          scrolledUnderElevation: 0,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          leading: GestureDetector(
            onTap: () => AppNavigator.back(),
            child: Padding(
              padding: EdgeInsets.only(left: 12.w),
              child: Icon(
                Icons.arrow_back_ios_new_rounded,
                size: 20.sp,
                color: AppColors.textPrimaryLight,
              ),
            ),
          ),
          title: Text(
            controller.isEditMode ? TKeys.editJob.tr : TKeys.createJob.tr,
            style: AppTextStyles.heading4.copyWith(
              color: AppColors.textPrimaryLight,
            ),
          ),
          centerTitle: true,
        ),
        body: Stack(
          children: [
            Form(
              key: controller.formKey,
              child: CustomScrollView(
                primary: false,
                physics: const ClampingScrollPhysics(),
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.manual,
                slivers: [
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 32.h),
                    sliver: SliverMainAxisGroup(
                      slivers: _buildFormSlivers(context).toList(),
                    ),
                  ),
                ],
              ),
            ),
            Obx(
              () => controller.isPrefilling.value
                  ? ColoredBox(
                      color: Theme.of(context).scaffoldBackgroundColor,
                      child: const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primary,
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }

  Iterable<Widget> _buildFormSlivers(BuildContext context) sync* {
    if (!controller.isEditMode) {
      yield SliverToBoxAdapter(
        child: RepaintBoundary(child: _buildHeroBanner()),
      );
    }

    final rows = <Widget>[
      // Category
      Obx(() {
        final err = controller.categoryError.value;
        final name =
            controller.selectedCategory.value?['name'] as String? ??
                controller.categoryLabel;
        return _FormRow(
          key: controller.categoryFieldKey,
          icon: Icons.category_outlined,
          iconColor: const Color(0xFF4A6CF7),
          title: TKeys.jobCategory.tr,
          subtitle: TKeys.selectCategory.tr,
          errorText: err,
          field: _RowDropdown(
            hint: TKeys.selectCategory.tr,
            value: name,
            isLoading: controller.isCategoriesLoading.value,
            onTap: () => _showCategorySheet(context),
          ),
        );
      }),
      // Subcategory (optional — only shown when admin added subs)
      Obx(() {
        if (!controller.hasSubcategories) {
          return const SizedBox.shrink();
        }
        final err = controller.subcategoryError.value;
        final subName =
            controller.selectedSubcategory.value?['name'] as String?;
        return _FormRow(
          icon: Icons.account_tree_outlined,
          iconColor: const Color(0xFF7B61FF),
          title: TKeys.subcategory.tr,
          subtitle:
              '${TKeys.selectSubcategory.tr} (${TKeys.optional.tr})',
          required: false,
          errorText: err,
          field: _RowDropdown(
            hint:
                '${TKeys.selectSubcategory.tr} (${TKeys.optional.tr})',
            value: subName,
            onTap: () => _showSubcategorySheet(context),
          ),
        );
      }),
      // Job title
      _FormRow(
        icon: Icons.work_outline_rounded,
        iconColor: AppColors.primary,
        title: TKeys.jobTitle.tr,
        subtitle: TKeys.fieldHelperJobTitle.tr,
        field: _RowTextField(
          controller: controller.titleCtrl,
          focusNode: controller.titleFocus,
          textInputAction: TextInputAction.next,
          onEditingComplete: () =>
              controller.descriptionFocus.requestFocus(),
          hint: TKeys.jobTitleHint.tr,
          validateOnEdit: controller.submitted,
          validator: (v) => (v == null || v.trim().isEmpty)
              ? TKeys.jobTitleRequired.tr
              : null,
        ),
      ),
      // Description (stacked — multiline)
      _FormRow(
        icon: Icons.description_outlined,
        iconColor: const Color(0xFF00B2A9),
        title: TKeys.jobDescription.tr,
        subtitle: TKeys.fieldHelperJobDescription.tr,
        required: false,
        stacked: true,
        field: _RowTextField(
          controller: controller.descriptionCtrl,
          focusNode: controller.descriptionFocus,
          hint: TKeys.jobDescriptionHintOptional.tr,
          maxLines: 4,
        ),
      ),
      // Skills (stacked)
      _FormRow(
        icon: Icons.psychology_outlined,
        iconColor: const Color(0xFF7B61FF),
        title: TKeys.requiredSkills.tr,
        required: false,
        subtitle: TKeys.fieldHelperRequiredSkills.tr,
        stacked: true,
        field: _RowTextField(
          controller: controller.skillsCtrl,
          focusNode: controller.skillsFocus,
          textInputAction: TextInputAction.next,
          onEditingComplete: () =>
              controller.experienceFocus.requestFocus(),
          hint: TKeys.requiredSkillsHintOptional.tr,
          maxLines: 3,
        ),
      ),
      // Experience
      _FormRow(
        icon: Icons.workspace_premium_outlined,
        iconColor: const Color(0xFFFFB800),
        title: TKeys.experience.tr,
        required: false,
        subtitle: TKeys.fieldHelperExperience.tr,
        field: _RowTextField(
          controller: controller.experienceCtrl,
          focusNode: controller.experienceFocus,
          textInputAction: TextInputAction.next,
          onEditingComplete: () =>
              controller.salaryMinFocus.requestFocus(),
          hint: TKeys.experienceHint.tr,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        ),
      ),
      // Salary min
      _FormRow(
        icon: Icons.payments_outlined,
        iconColor: const Color(0xFF00C48C),
        title: '${TKeys.salaryMinShort.tr} (₹)',
        subtitle: TKeys.fieldHelperSalary.tr,
        field: _RowTextField(
          controller: controller.salaryMinCtrl,
          focusNode: controller.salaryMinFocus,
          textInputAction: TextInputAction.next,
          onEditingComplete: () =>
              controller.salaryMaxFocus.requestFocus(),
          hint: '30000',
          prefixText: '₹ ',
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          validateOnEdit: controller.submitted,
          validator: (v) {
            if (v == null || v.trim().isEmpty) {
              return TKeys.salaryMinRequired.tr;
            }
            final min = int.tryParse(v.trim());
            final max = int.tryParse(
              controller.salaryMaxCtrl.text.trim(),
            );
            if (min != null && max != null && max <= min) {
              return TKeys.salaryMustBeLessThanMax.tr;
            }
            return null;
          },
        ),
      ),
      // Salary max
      _FormRow(
        icon: Icons.payments_outlined,
        iconColor: const Color(0xFF00C48C),
        title: '${TKeys.salaryMaxShort.tr} (₹)',
        required: true,
        field: _RowTextField(
          controller: controller.salaryMaxCtrl,
          focusNode: controller.salaryMaxFocus,
          textInputAction: TextInputAction.next,
          onEditingComplete: () =>
              controller.openingsFocus.requestFocus(),
          hint: '60000',
          prefixText: '₹ ',
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          validateOnEdit: controller.submitted,
          validator: (v) {
            if (v == null || v.trim().isEmpty) {
              return TKeys.salaryMaxRequired.tr;
            }
            final max = int.tryParse(v.trim());
            final min = int.tryParse(
              controller.salaryMinCtrl.text.trim(),
            );
            if (min != null && max != null && max <= min) {
              return TKeys.salaryMustBeGreaterThanMin.tr;
            }
            return null;
          },
        ),
      ),
      // Job type
      Obx(
        () => _FormRow(
          icon: Icons.schedule_outlined,
          iconColor: AppColors.primary,
          title: TKeys.jobType.tr,
          required: false,
          subtitle: TKeys.fieldHelperJobType.tr,
          field: _RowDropdown(
            hint: TKeys.selectJobType.tr,
            value: _jobTypeLabel(controller.selectedJobType.value),
            onTap: () => _showJobTypeSheet(context),
          ),
        ),
      ),
      // Audience
      Obx(() {
        final _ = Get.locale?.languageCode;
        return _FormRow(
          icon: Icons.groups_outlined,
          iconColor: const Color(0xFFFF4D8B),
          title: TKeys.targetAudience.tr,
          field: _RowDropdown(
            hint: TKeys.selectAudience.tr,
            value: controller.selectedTargetUserType.value.isEmpty
                ? null
                : _audienceLabel(controller.selectedTargetUserType.value),
            onTap: () => _showAudienceSheet(context),
          ),
        );
      }),
      Obx(() {
        final status = controller.selectedStatus.value;
        return _FormRow(
          icon: Icons.campaign_outlined,
          iconColor: AppColors.primary,
          title: TKeys.selectStatus.tr,
          field: _RowDropdown(
            hint: TKeys.selectStatus.tr,
            value: status.isEmpty
                ? null
                : JobModel.postingStatusLabel(status),
            onTap: status == 'closed'
                ? null
                : () => _showStatusSheet(context),
          ),
        );
      }),
      // Openings stepper
      _FormRow(
        icon: Icons.group_add_outlined,
        iconColor: const Color(0xFF7B61FF),
        title: TKeys.openings.tr,
        field: _OpeningsStepper(
          controller: controller.openingsCtrl,
          focusNode: controller.openingsFocus,
        ),
      ),
      // Hidden by request:
      // - City
      // - Tehsil
      // - Job location
      // - Last date to apply
    ];
    // Separate paint boundaries let the viewport skip off-screen rows.
    // The fields remain mounted so Form.validate still checks every input.
    yield DecoratedSliver(
      decoration: BoxDecoration(
        color: AppColors.cardLight,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(color: AppColors.borderLight),
      ),
      sliver: SliverMainAxisGroup(
        slivers: [
          for (final row in rows)
            SliverToBoxAdapter(child: RepaintBoundary(child: row)),
        ],
      ),
    );
    yield SliverToBoxAdapter(
      child: RepaintBoundary(child: _buildSubmitFooter()),
    );
  }

  Widget _buildSubmitFooter() => Column(
    children: [
      SizedBox(height: 20.h),
      Obx(
        () => SizedBox(
          width: double.infinity,
          height: 52.h,
          child: ElevatedButton(
            onPressed: controller.isLoading || controller.isPrefilling.value
                ? null
                : controller.submit,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.6),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14.r),
              ),
              elevation: 0,
            ),
            child: controller.isLoading
                ? SizedBox(
                    width: 20.w,
                    height: 20.w,
                    child: const CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.send_rounded, size: 18.sp),
                      SizedBox(width: 8.w),
                      Text(
                        controller.isEditMode
                            ? TKeys.updateJob.tr
                            : TKeys.createJob.tr,
                        style: TextStyle(
                          fontSize: 16.sp,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
      SizedBox(height: 10.h),
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.lock_outline_rounded,
              size: 14.sp, color: AppColors.success),
          SizedBox(width: 6.w),
          Text(
            TKeys.yourInfoSafe.tr,
            style: AppTextStyles.caption.copyWith(
              color: AppColors.textSecondaryLight,
            ),
          ),
        ],
      ),
      SizedBox(height: 8.h),
    ],
  );

  Future<void> _openCityFromCreateForm(BuildContext context) async {
    controller.unfocusAllFields();
    try {
      final loaded =
          await controller.locationPicker.ensureCitiesLoaded(onError: (msg) {
        controller.showError(msg);
      });
      if (!loaded || !context.mounted) return;
      final items =
          List<Map<String, dynamic>>.from(controller.locationPicker.cities);
      _showSearchSheet<Map<String, dynamic>>(
        context,
        title: TKeys.selectCityTitle.tr,
        items: items,
        displayLabel: (c) => c['name']?.toString() ?? '',
        onSelected: (city) {
          controller.locationPicker.onCitySelected(city);
        },
      );
    } catch (_) {
      controller.showError(TKeys.failedToLoadCities.tr);
    }
  }

  Future<void> _openTehsilFromCreateForm(BuildContext context) async {
    controller.unfocusAllFields();
    if (controller.locationPicker.selectedCity.value == null) {
      controller.showError(TKeys.selectCityFirst.tr);
      return;
    }
    try {
      await controller.locationPicker.prepareLocalitiesForPicker(
        onError: (msg) => controller.showError(msg),
      );
      if (!context.mounted) return;
      final items =
          List<Map<String, dynamic>>.from(controller.locationPicker.localities);
      _showSearchSheet<Map<String, dynamic>>(
        context,
        title: TKeys.selectTehsilTitle.tr,
        items: items,
        displayLabel: localityDisplayLabel,
        onSelected: (item) {
          controller.locationPicker.onLocalitySelected(item);
        },
      );
    } catch (_) {
      controller.showError(TKeys.failedToLoadLocalities.tr);
    }
  }

  Widget _buildHeroBanner() {
    return Container(
      width: double.infinity,
      margin: EdgeInsets.only(bottom: 14.h),
      padding: EdgeInsets.fromLTRB(16.w, 14.h, 16.w, 14.h),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.primary.withValues(alpha: 0.14),
            const Color(0xFFFFE8D6),
          ],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(16.r),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  TKeys.createJobOpportunityTitle.tr,
                  style: AppTextStyles.labelLarge.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimaryLight,
                    fontSize: 15.sp,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  TKeys.createJobOpportunityDesc.tr,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondaryLight,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 10.w),
          Container(
            width: 52.w,
            height: 52.w,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(14.r),
            ),
            child: Icon(
              Icons.campaign_rounded,
              color: AppColors.primary,
              size: 28.sp,
            ),
          ),
        ],
      ),
    );
  }

  Widget _gap() => SizedBox(height: 16.h);

  Widget _validationText(String msg) => Padding(
    padding: EdgeInsets.only(top: 4.h),
    child: Text(msg, style: TextStyle(fontSize: 11.sp, color: AppColors.error)),
  );

  Widget _textField({
    required TextEditingController controller,
    required String hint,
    FocusNode? focusNode,
    TextInputAction? textInputAction,
    VoidCallback? onEditingComplete,
    int maxLines = 1,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
    ValueChanged<String>? onChanged,
    Color? iconColor,
  }) {
    final accent = iconColor ?? AppColors.primary;
    return TextFormField(
      controller: controller,
      focusNode: focusNode,
      textInputAction: textInputAction,
      onEditingComplete: onEditingComplete,
      maxLines: maxLines,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      validator: validator,
      onChanged: onChanged,
      style: TextStyle(fontSize: 14.sp, color: AppColors.textPrimaryLight),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(fontSize: 14.sp, color: AppColors.textHintLight),
        isDense: true,
        filled: true,
        fillColor: AppColors.screenBackground,
        contentPadding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12.r),
          borderSide: BorderSide(color: accent.withOpacity(0.2)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12.r),
          borderSide: BorderSide(color: accent.withOpacity(0.2)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12.r),
          borderSide: BorderSide(color: accent, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12.r),
          borderSide: const BorderSide(color: AppColors.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12.r),
          borderSide: const BorderSide(color: AppColors.error, width: 1.5),
        ),
        errorStyle: TextStyle(fontSize: 11.sp, color: AppColors.error),
      ),
    );
  }

  Widget _salaryField({
    required String label,
    required TextEditingController controller,
    required String hint,
    FocusNode? focusNode,
    TextInputAction? textInputAction,
    VoidCallback? onEditingComplete,
    String? Function(String?)? validator,
  }) {
    const accent = Color(0xFF00C48C);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(left: 2.w, bottom: 6.h),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.sp,
              fontWeight: FontWeight.w600,
              color: accent,
            ),
          ),
        ),
        TextFormField(
          controller: controller,
          focusNode: focusNode,
          textInputAction: textInputAction,
          onEditingComplete: onEditingComplete,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          validator: validator,
          style: TextStyle(
            fontSize: 15.sp,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimaryLight,
            letterSpacing: 0.3,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
              fontSize: 14.sp,
              fontWeight: FontWeight.w400,
              color: AppColors.textHintLight,
            ),
            isDense: true,
            filled: true,
            fillColor: AppColors.screenBackground,
            prefixText: '₹ ',
            prefixStyle: TextStyle(
              fontSize: 15.sp,
              fontWeight: FontWeight.w600,
              color: accent,
            ),
            contentPadding: EdgeInsets.symmetric(
              horizontal: 12.w,
              vertical: 14.h,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.r),
              borderSide: BorderSide(color: accent.withOpacity(0.25)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.r),
              borderSide: BorderSide(color: accent.withOpacity(0.25)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.r),
              borderSide: const BorderSide(color: accent, width: 1.5),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.r),
              borderSide: const BorderSide(color: AppColors.error),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.r),
              borderSide: const BorderSide(color: AppColors.error, width: 1.5),
            ),
            errorStyle: TextStyle(fontSize: 10.sp, color: AppColors.error),
            errorMaxLines: 2,
          ),
        ),
      ],
    );
  }

  Future<T?> _showPicker<T>(
    BuildContext context, {
    bool isScrollControlled = false,
    required WidgetBuilder builder,
  }) async {
    if (_pickerIsOpen) return null;
    _pickerIsOpen = true;
    controller.unfocusAllFields();
    try {
      return await showModalBottomSheet<T>(
        context: context,
        isScrollControlled: isScrollControlled,
        requestFocus: false,
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
        ),
        builder: builder,
      );
    } finally {
      _pickerIsOpen = false;
    }
  }

  Future<void> _showSearchSheet<T>(
    BuildContext context, {
    required String title,
    required List<T> items,
    required String Function(T) displayLabel,
    required void Function(T) onSelected,
  }) async {
    final selection = await _showPicker<T>(
      context,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        top: false,
        child: _SearchSheet<T>(
          title: title,
          items: items,
          displayLabel: displayLabel,
          onSelected: (item) => Navigator.of(sheetContext).pop(item),
        ),
      ),
    );
    if (selection != null && context.mounted) onSelected(selection);
  }

  void _showCategorySheet(BuildContext context) async {
    await controller.loadCategories();
    if (!context.mounted) return;
    final items = List<Map<String, dynamic>>.from(controller.categories);
    if (items.isEmpty) {
      controller.showError(TKeys.failedToLoadCategories.tr);
      return;
    }
    _showSearchSheet<Map<String, dynamic>>(
      context,
      title: TKeys.selectCategory.tr,
      items: items,
      displayLabel: (item) => item['name']?.toString() ?? '',
      onSelected: controller.selectCategory,
    );
  }

  void _showSubcategorySheet(BuildContext context) {
    if (controller.selectedCategory.value == null) {
      controller.showError(TKeys.pleaseSelectCategory.tr);
      return;
    }
    final items = List<Map<String, dynamic>>.from(controller.subcategories);
    if (items.isEmpty) return;
    _showSearchSheet<Map<String, dynamic>>(
      context,
      title: TKeys.selectSubcategory.tr,
      items: items,
      displayLabel: (item) => item['name']?.toString() ?? '',
      onSelected: controller.selectSubcategory,
    );
  }

  void _showJobTypeSheet(BuildContext context) {
    _showOptionsSheet(
      context,
      title: TKeys.selectJobType.tr,
      options: [
        MapEntry('full_time', TKeys.fullTime.tr),
        MapEntry('part_time', TKeys.partTime.tr),
        MapEntry('contract', TKeys.jobTypeContract.tr),
      ],
      currentValue: controller.selectedJobType.value,
      onSelected: controller.setJobType,
    );
  }

  void _showAudienceSheet(BuildContext context) {
    _showOptionsSheet(
      context,
      title: TKeys.selectAudience.tr,
      options: [
        MapEntry('both', Helpers.targetUserTypeLabel('both')),
        MapEntry('educated', Helpers.targetUserTypeLabel('educated')),
        MapEntry('uneducated', Helpers.targetUserTypeLabel('uneducated')),
      ],
      currentValue: controller.selectedTargetUserType.value,
      leadingIconFor: Helpers.targetUserTypeIcon,
      onSelected: (v) => controller.selectedTargetUserType.value = v,
    );
  }

  void _showStatusSheet(BuildContext context) {
    if (controller.isEditMode && controller.originalPostingStatus == 'active') {
      controller.showError(TKeys.publishedJobCannotBeDraft.tr);
      return;
    }
    _showOptionsSheet(
      context,
      title: TKeys.selectStatus.tr,
      options: [
        if (controller.canSaveAsDraft) MapEntry('draft', TKeys.statusDraft.tr),
        MapEntry('active', TKeys.jobActive.tr),
      ],
      currentValue: controller.selectedStatus.value,
      onSelected: controller.selectPostingStatus,
    );
  }

  void _showOptionsSheet(
    BuildContext context, {
    required String title,
    required List<MapEntry<String, String>> options,
    required String currentValue,
    required ValueChanged<String> onSelected,
    IconData Function(String key)? leadingIconFor,
  }) async {
    final selection = await _showPicker<String>(
      context,
      builder:
          (sheetContext) => SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(20.w, 14.h, 20.w, 20.h),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 36.w,
                      height: 4.h,
                      decoration: BoxDecoration(
                        color: AppColors.borderLight,
                        borderRadius: BorderRadius.circular(2.r),
                      ),
                    ),
                  ),
                  SizedBox(height: 14.h),
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimaryLight,
                    ),
                  ),
                  SizedBox(height: 8.h),
                  ...options.map(
                    (e) => ListTile(
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 4.w,
                        vertical: 2.h,
                      ),
                      leading: leadingIconFor == null
                          ? null
                          : Icon(
                              leadingIconFor(e.key),
                              size: 22.sp,
                              color: AppColors.primary,
                            ),
                      title: Text(
                        e.value,
                        style: TextStyle(
                          fontSize: 14.sp,
                          color: AppColors.textPrimaryLight,
                        ),
                      ),
                      trailing:
                          currentValue == e.key
                              ? Icon(
                                Icons.check_rounded,
                                color: AppColors.primary,
                                size: 18.sp,
                              )
                              : null,
                      onTap: () => Navigator.of(sheetContext).pop(e.key),
                    ),
                  ),
                ],
              ),
            ),
          ),
    );
    if (selection != null && context.mounted) onSelected(selection);
  }

  static String _jobTypeLabel(String v) {
    final map = {
      'full_time': TKeys.fullTime.tr,
      'part_time': TKeys.partTime.tr,
      'contract': TKeys.jobTypeContract.tr,
    };
    return map[v] ?? v;
  }

  static String _audienceLabel(String v) => Helpers.targetUserTypeLabel(v);
}

// ─── Form Section Card ────────────────────────────────────────────────────────

class _FormSectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final List<Widget> children;

  const _FormSectionCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: color.withOpacity(0.15)),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [color.withOpacity(0.14), color.withOpacity(0.05)],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              borderRadius: BorderRadius.vertical(top: Radius.circular(15.r)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 36.w,
                  height: 36.w,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.18),
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  child: Icon(icon, size: 20.sp, color: color),
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: Text(
                    title,
                    style: AppTextStyles.labelLarge.copyWith(
                      fontWeight: FontWeight.w700,
                      color: color,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(14.w, 14.h, 14.w, 16.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: children,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Skills Hint ──────────────────────────────────────────────────────────────

class _SkillsHint extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: const Color(0xFF7B61FF).withOpacity(0.06),
        borderRadius: BorderRadius.circular(10.r),
        border: Border.all(
          color: const Color(0xFF7B61FF).withOpacity(0.15),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline_rounded,
            size: 16.sp,
            color: const Color(0xFF7B61FF),
          ),
          SizedBox(width: 8.w),
          Expanded(
            child: Text(
              TKeys.skillsCommaHint.tr,
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textSecondaryLight,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Form row: icon+title on top, input just below (full width) ────────────

class _FormRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String? subtitle;
  final bool required;
  final Widget field;
  final String? errorText;
  final bool stacked; // kept for call-sites; layout is always title→field
  final bool showDivider;

  const _FormRow({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.title,
    this.subtitle,
    this.required = true,
    required this.field,
    this.errorText,
    this.stacked = true,
    this.showDivider = true,
  });

  static double get fieldHeight => 44.h;
  static double get iconSize => 40.w;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isNarrow = width < 360;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 12.h),
      decoration: BoxDecoration(
        border: showDivider
            ? Border(
                bottom: BorderSide(color: AppColors.dividerLight, width: 1),
              )
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title row: icon + title (vertically center-aligned)
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: iconSize,
                height: iconSize,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Icon(icon, size: 20.sp, color: iconColor),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text.rich(
                      TextSpan(
                        text: title,
                        style: TextStyle(
                          fontSize: isNarrow ? 12.sp : 13.sp,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimaryLight,
                          height: 1.2,
                        ),
                        children: required
                            ? [
                                TextSpan(
                                  text: ' *',
                                  style: TextStyle(
                                    color: AppColors.error,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ]
                            : null,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
                      SizedBox(height: 2.h),
                      Text(
                        subtitle!,
                        style: TextStyle(
                          fontSize: isNarrow ? 9.5.sp : 10.sp,
                          color: AppColors.textHintLight,
                          height: 1.2,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 10.h),
          // Input field just below title
          SizedBox(width: double.infinity, child: field),
          if (errorText != null && errorText!.isNotEmpty)
            Padding(
              padding: EdgeInsets.only(top: 6.h),
              child: Text(
                errorText!,
                style: TextStyle(fontSize: 11.sp, color: AppColors.error),
              ),
            ),
        ],
      ),
    );
  }
}

class _RowDropdown extends StatelessWidget {
  final String hint;
  final String? value;
  final bool isLoading;
  final VoidCallback? onTap;

  const _RowDropdown({
    required this.hint,
    this.value,
    this.isLoading = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        height: _FormRow.fieldHeight,
        width: double.infinity,
        padding: EdgeInsets.symmetric(horizontal: 10.w),
        alignment: Alignment.centerLeft,
        decoration: BoxDecoration(
          color: AppColors.screenBackground,
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(color: AppColors.borderLight),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                value ?? hint,
                style: TextStyle(
                  fontSize: 13.sp,
                  fontWeight: value != null ? FontWeight.w600 : FontWeight.w400,
                  color: value != null
                      ? AppColors.textPrimaryLight
                      : AppColors.textHintLight,
                  height: 1.2,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (isLoading)
              SizedBox(
                width: 16.w,
                height: 16.w,
                child: const CircularProgressIndicator(
                  strokeWidth: 1.6,
                  color: AppColors.primary,
                ),
              )
            else if (onTap != null)
              Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 20.sp,
                color: AppColors.textSecondaryLight,
              ),
          ],
        ),
      ),
    );
  }
}

class _RowTextField extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode? focusNode;
  final String hint;
  final TextInputAction? textInputAction;
  final VoidCallback? onEditingComplete;
  final int maxLines;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final String? Function(String?)? validator;
  final String? prefixText;
  final RxBool? validateOnEdit;

  const _RowTextField({
    required this.controller,
    this.focusNode,
    required this.hint,
    this.textInputAction,
    this.onEditingComplete,
    this.maxLines = 1,
    this.keyboardType,
    this.inputFormatters,
    this.validator,
    this.prefixText,
    this.validateOnEdit,
  });

  @override
  Widget build(BuildContext context) {
    final validation = validateOnEdit;
    if (validation != null) {
      return Obx(() => _buildInput(
            validation.value
                ? AutovalidateMode.onUserInteraction
                : AutovalidateMode.disabled,
          ));
    }
    final node = focusNode;
    if (maxLines > 1 && node != null) {
      return ListenableBuilder(
        listenable: node,
        builder: (_, _) => _buildInput(
          AutovalidateMode.disabled,
          scrollPhysics: node.hasFocus
              ? null
              : const NeverScrollableScrollPhysics(),
        ),
      );
    }
    return _buildInput(AutovalidateMode.disabled);
  }

  Widget _buildInput(
    AutovalidateMode autovalidateMode, {
    ScrollPhysics? scrollPhysics,
  }) {
    final isMulti = maxLines > 1;
    return TextFormField(
      controller: controller,
      focusNode: focusNode,
      textInputAction: textInputAction,
      onEditingComplete: onEditingComplete,
      maxLines: maxLines,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      validator: validator,
      autovalidateMode: autovalidateMode,
      scrollPhysics: scrollPhysics,
      style: TextStyle(
        fontSize: 13.sp,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimaryLight,
        height: 1.2,
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(
          fontSize: 12.sp,
          color: AppColors.textHintLight,
          fontWeight: FontWeight.w400,
        ),
        prefixText: prefixText,
        prefixStyle: TextStyle(
          fontSize: 13.sp,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimaryLight,
        ),
        isDense: true,
        filled: true,
        fillColor: AppColors.screenBackground,
        constraints: isMulti
            ? null
            : BoxConstraints(minHeight: _FormRow.fieldHeight),
        contentPadding: EdgeInsets.symmetric(
          horizontal: 10.w,
          vertical: isMulti ? 10.h : 12.h,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12.r),
          borderSide: BorderSide(color: AppColors.borderLight),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12.r),
          borderSide: BorderSide(color: AppColors.borderLight),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12.r),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12.r),
          borderSide: const BorderSide(color: AppColors.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12.r),
          borderSide: const BorderSide(color: AppColors.error, width: 1.4),
        ),
        errorStyle: TextStyle(fontSize: 10.sp, color: AppColors.error),
        errorMaxLines: 2,
      ),
    );
  }
}

class _OpeningsStepper extends StatefulWidget {
  final TextEditingController controller;
  final FocusNode? focusNode;

  const _OpeningsStepper({
    required this.controller,
    this.focusNode,
  });

  @override
  State<_OpeningsStepper> createState() => _OpeningsStepperState();
}

class _OpeningsStepperState extends State<_OpeningsStepper> {
  int get _value {
    final n = int.tryParse(widget.controller.text.trim());
    return (n == null || n < 1) ? 1 : n;
  }

  void _set(int value) {
    final next = value.clamp(1, 999);
    widget.controller.text = '$next';
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final value = _value;
    return FormField<int>(
      initialValue: value,
      validator: (_) {
        if (widget.controller.text.trim().isEmpty) {
          return TKeys.openingsRequired.tr;
        }
        if (_value < 1) return TKeys.openingsInvalid.tr;
        return null;
      },
      builder: (state) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: _FormRow.fieldHeight,
              width: double.infinity,
              decoration: BoxDecoration(
                color: AppColors.screenBackground,
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(color: AppColors.borderLight),
              ),
              child: Row(
                children: [
                  _stepBtn(
                    icon: Icons.remove_rounded,
                    onTap: () {
                      _set(value - 1);
                      state.didChange(_value);
                    },
                  ),
                  Expanded(
                    child: Text(
                      '$value',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 17.sp,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimaryLight,
                      ),
                    ),
                  ),
                  _stepBtn(
                    icon: Icons.add_rounded,
                    onTap: () {
                      _set(value + 1);
                      state.didChange(_value);
                    },
                    color: const Color(0xFF7B61FF),
                  ),
                ],
              ),
            ),
            if (state.hasError)
              Padding(
                padding: EdgeInsets.only(top: 4.h),
                child: Text(
                  state.errorText!,
                  style: TextStyle(fontSize: 10.sp, color: AppColors.error),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _stepBtn({
    required IconData icon,
    required VoidCallback onTap,
    Color? color,
  }) {
    final c = color ?? AppColors.textSecondaryLight;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12.r),
      child: SizedBox(
        width: 52.w,
        height: _FormRow.fieldHeight,
        child: Icon(icon, size: 26.sp, color: c),
      ),
    );
  }
}

// ─── Field Label ─────────────────────────────────────────────────────────────

class _FieldLabel extends StatelessWidget {
  final String label;
  final bool required;
  final IconData? icon;
  final Color? iconColor;

  const _FieldLabel(
    this.label, {
    this.required = true,
    this.icon,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    final accent = iconColor ?? AppColors.primary;
    return Padding(
      padding: EdgeInsets.only(bottom: 8.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Container(
              width: 28.w,
              height: 28.w,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: accent.withOpacity(0.12),
                borderRadius: BorderRadius.circular(8.r),
              ),
              child: Icon(icon, size: 16.sp, color: accent),
            ),
            SizedBox(width: 8.w),
          ],
          Expanded(
            child: Text.rich(
              TextSpan(
                text: label,
                style: TextStyle(
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimaryLight,
                  height: 1.2,
                ),
                children: required
                    ? [
                        TextSpan(
                          text: ' *',
                          style: TextStyle(
                            color: AppColors.error,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ]
                    : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Salary Range Field ───────────────────────────────────────────────────────

class _SalaryRangeField extends StatelessWidget {
  final CreateJobController controller;
  const _SalaryRangeField({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Obx(
          () => GestureDetector(
            onTap: controller.toggleSalaryFields,
            child: Container(
              padding: EdgeInsets.symmetric(vertical: 10.h),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: AppColors.borderLight),
                ),
              ),
              child: Row(
                children: [
                  Text(
                    _salaryDisplay(),
                    style: TextStyle(
                      fontSize: 14.sp,
                      color:
                          _salaryDisplay() == 'Select'
                              ? AppColors.textHintLight
                              : AppColors.textPrimaryLight,
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    controller.showSalaryFields.value
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    size: 20.sp,
                    color: AppColors.textSecondaryLight,
                  ),
                ],
              ),
            ),
          ),
        ),
        Obx(
          () =>
              controller.showSalaryFields.value
                  ? Padding(
                    padding: EdgeInsets.only(top: 14.h),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _FieldLabel('Min Salary', required: false),
                              TextFormField(
                                controller: controller.salaryMinCtrl,
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                style: TextStyle(
                                  fontSize: 14.sp,
                                  color: AppColors.textPrimaryLight,
                                ),
                                decoration: _underlineDecoration('e.g. 30000'),
                                validator: (v) {
                                  if (controller.showSalaryFields.value &&
                                      (v == null || v.trim().isEmpty)) {
                                    return 'Required';
                                  }
                                  return null;
                                },
                              ),
                            ],
                          ),
                        ),
                        SizedBox(width: 16.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _FieldLabel('Max Salary', required: false),
                              TextFormField(
                                controller: controller.salaryMaxCtrl,
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                style: TextStyle(
                                  fontSize: 14.sp,
                                  color: AppColors.textPrimaryLight,
                                ),
                                decoration: _underlineDecoration('e.g. 60000'),
                                validator: (v) {
                                  if (controller.showSalaryFields.value &&
                                      (v == null || v.trim().isEmpty)) {
                                    return 'Required';
                                  }
                                  return null;
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  )
                  : const SizedBox.shrink(),
        ),
      ],
    );
  }

  String _salaryDisplay() {
    final min = controller.salaryMinCtrl.text.trim();
    final max = controller.salaryMaxCtrl.text.trim();
    if (min.isNotEmpty && max.isNotEmpty) return '$min - $max';
    if (min.isNotEmpty) return 'Min: $min';
    if (max.isNotEmpty) return 'Max: $max';
    return 'Select';
  }

  InputDecoration _underlineDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(fontSize: 14.sp, color: AppColors.textHintLight),
      isDense: true,
      contentPadding: EdgeInsets.symmetric(vertical: 10.h),
      border: UnderlineInputBorder(
        borderSide: BorderSide(color: AppColors.borderLight),
      ),
      enabledBorder: UnderlineInputBorder(
        borderSide: BorderSide(color: AppColors.borderLight),
      ),
      focusedBorder: UnderlineInputBorder(
        borderSide: BorderSide(color: AppColors.primary, width: 1.5),
      ),
      errorBorder: UnderlineInputBorder(
        borderSide: BorderSide(color: AppColors.error),
      ),
      focusedErrorBorder: UnderlineInputBorder(
        borderSide: BorderSide(color: AppColors.error, width: 1.5),
      ),
    );
  }
}

// ─── Dropdown tile (underline style) ─────────────────────────────────────────

class _DropdownTile extends StatelessWidget {
  final String hint;
  final String? value;
  final bool isLoading;
  final VoidCallback onTap;
  final Color? iconColor;

  const _DropdownTile({
    required this.hint,
    this.value,
    this.isLoading = false,
    required this.onTap,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    final accent = iconColor ?? AppColors.primary;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        FocusScope.of(context).unfocus();
        onTap();
      },
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
        decoration: BoxDecoration(
          color: accent.withOpacity(0.05),
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(color: accent.withOpacity(0.2)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                value ?? hint,
                style: TextStyle(
                  fontSize: 14.sp,
                  color: value != null
                      ? AppColors.textPrimaryLight
                      : AppColors.textHintLight,
                ),
              ),
            ),
            if (isLoading)
              SizedBox(
                width: 14.w,
                height: 14.w,
                child: CircularProgressIndicator(
                  strokeWidth: 1.5,
                  color: accent,
                ),
              )
            else
              Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 20.sp,
                color: accent,
              ),
          ],
        ),
      ),
    );
  }
}

// ─── Job Type Toggle ──────────────────────────────────────────────────────────

class _JobTypeToggle extends StatelessWidget {
  final String selected;
  final void Function(String) onChanged;
  const _JobTypeToggle({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    const types = [
      ('full_time', 'Full Time'),
      ('part_time', 'Part Time'),
      ('contract', 'Contract'),
    ];
    return Row(
      children: List.generate(types.length, (i) {
        final (value, label) = types[i];
        final isActive = selected == value;
        return Expanded(
          child: GestureDetector(
            onTap: () => onChanged(value),
            child: Container(
              margin: EdgeInsets.only(right: i < types.length - 1 ? 8.w : 0),
              padding: EdgeInsets.symmetric(vertical: 10.h),
              decoration: BoxDecoration(
                color: isActive ? AppColors.primary : Colors.white,
                borderRadius: BorderRadius.circular(6.r),
                border: Border.all(
                  color: isActive ? AppColors.primary : AppColors.borderLight,
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13.sp,
                  fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                  color: isActive ? Colors.white : AppColors.textSecondaryLight,
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}

// ─── Date/Time tile ───────────────────────────────────────────────────────────

class _DateTimeTile extends StatelessWidget {
  final String text;
  final String hint;
  final IconData? icon;
  final Color? color;
  final VoidCallback onTap;

  const _DateTimeTile({
    required this.text,
    required this.hint,
    this.icon,
    this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final accent = color ?? AppColors.primary;
    final isEmpty = text.isEmpty;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        FocusScope.of(context).unfocus();
        onTap();
      },
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 14.h, horizontal: 14.w),
        decoration: BoxDecoration(
          color: accent.withOpacity(0.05),
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(color: accent.withOpacity(0.2)),
        ),
        child: Row(
          children: [
            if (icon != null) ...[
              Icon(icon, size: 20.sp, color: accent),
              SizedBox(width: 10.w),
            ],
            Expanded(
              child: Text(
                isEmpty ? hint : text,
                style: TextStyle(
                  fontSize: 14.sp,
                  color: isEmpty
                      ? AppColors.textHintLight
                      : AppColors.textPrimaryLight,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Icon(Icons.chevron_right_rounded, size: 20.sp, color: accent),
          ],
        ),
      ),
    );
  }
}

// ─── Search bottom sheet ──────────────────────────────────────────────────────

class _SearchSheet<T> extends StatefulWidget {
  final String title;
  final List<T> items;
  final String Function(T) displayLabel;
  final void Function(T) onSelected;

  const _SearchSheet({
    required this.title,
    required this.items,
    required this.displayLabel,
    required this.onSelected,
  });

  @override
  State<_SearchSheet<T>> createState() => _SearchSheetState<T>();
}

class _SearchSheetState<T> extends State<_SearchSheet<T>> {
  final _ctrl = TextEditingController();
  late List<T> _filtered;

  @override
  void initState() {
    super.initState();
    _filtered = List.from(widget.items);
    _ctrl.addListener(_filter);
  }

  void _filter() {
    final q = _ctrl.text.toLowerCase();
    setState(() {
      _filtered =
          widget.items
              .where((e) => widget.displayLabel(e).toLowerCase().contains(q))
              .toList();
    });
  }

  @override
  void dispose() {
    _ctrl.removeListener(_filter);
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.65,
        ),
        padding: EdgeInsets.fromLTRB(20.w, 14.h, 20.w, 0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36.w,
                height: 4.h,
                decoration: BoxDecoration(
                  color: AppColors.borderLight,
                  borderRadius: BorderRadius.circular(2.r),
                ),
              ),
            ),
            SizedBox(height: 14.h),
            Text(
              widget.title,
              style: TextStyle(
                fontSize: 16.sp,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimaryLight,
              ),
            ),
            SizedBox(height: 12.h),
            TextField(
              controller: _ctrl,
              style: TextStyle(
                fontSize: 14.sp,
                color: AppColors.textPrimaryLight,
              ),
              decoration: InputDecoration(
                hintText: TKeys.searchPlaceholder.tr,
                hintStyle: TextStyle(
                  fontSize: 14.sp,
                  color: AppColors.textHintLight,
                ),
                prefixIcon: Icon(
                  Icons.search_rounded,
                  size: 20.sp,
                  color: AppColors.textSecondaryLight,
                ),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 12.w,
                  vertical: 10.h,
                ),
                filled: true,
                fillColor: AppColors.screenBackground,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10.r),
                  borderSide: BorderSide(color: AppColors.borderLight),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10.r),
                  borderSide: BorderSide(color: AppColors.borderLight),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10.r),
                  borderSide: BorderSide(color: AppColors.primary, width: 1.5),
                ),
              ),
            ),
            SizedBox(height: 8.h),
            Flexible(
              child:
                  _filtered.isEmpty
                      ? Padding(
                        padding: EdgeInsets.symmetric(vertical: 24.h),
                        child: Center(
                          child: Text(
                            TKeys.noResultsFound.tr,
                            style: TextStyle(
                              fontSize: 14.sp,
                              color: AppColors.textSecondaryLight,
                            ),
                          ),
                        ),
                      )
                      : ListView.separated(
                        shrinkWrap: true,
                        itemCount: _filtered.length,
                        separatorBuilder:
                            (_, __) => Divider(
                              color: AppColors.dividerLight,
                              height: 1,
                            ),
                        itemBuilder: (_, i) {
                          final item = _filtered[i];
                          return ListTile(
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 4.w,
                              vertical: 2.h,
                            ),
                            title: Text(
                              widget.displayLabel(item),
                              style: TextStyle(
                                fontSize: 14.sp,
                                color: AppColors.textPrimaryLight,
                              ),
                            ),
                            onTap: () => widget.onSelected(item),
                          );
                        },
                      ),
            ),
            SizedBox(height: 8.h),
          ],
        ),
      ),
    );
  }
}

// ─── Section Header ───────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader(this.title);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Divider(color: AppColors.borderLight, height: 1),
        SizedBox(height: 12.h),
        Text(
          title,
          style: TextStyle(
            fontSize: 11.sp,
            fontWeight: FontWeight.w700,
            color: AppColors.textSecondaryLight,
            letterSpacing: 0.6,
          ),
        ),
      ],
    );
  }
}
