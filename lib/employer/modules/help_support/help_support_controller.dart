import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/base_controller.dart';
import '../../localization/translation_keys.dart';
import '../../utils/form_focus_helper.dart';

class HelpSupportController extends BaseController {
  static HelpSupportController get to => Get.find();

  final subjectCtrl = TextEditingController();
  final messageCtrl = TextEditingController();
  final formKey = GlobalKey<FormState>();
  final _expandedFaq = Rxn<int>();

  int? get expandedFaq => _expandedFaq.value;

  /// FAQ entries store translation keys (resolved with `.tr` in UI).
  static const faqs = [
    {'q': TKeys.faqPostJobQ, 'a': TKeys.faqPostJobA},
    {'q': TKeys.faqVerificationQ, 'a': TKeys.faqVerificationA},
    {'q': TKeys.faqContactCandidateQ, 'a': TKeys.faqContactCandidateA},
    {'q': TKeys.faqEditJobQ, 'a': TKeys.faqEditJobA},
    {'q': TKeys.faqChangeLanguageQ, 'a': TKeys.faqChangeLanguageA},
  ];

  void toggleFaq(int index) {
    _expandedFaq.value = _expandedFaq.value == index ? null : index;
  }

  @override
  void onClose() {
    subjectCtrl.dispose();
    messageCtrl.dispose();
    super.onClose();
  }

  Future<void> submitTicket() async {
    if (!FormFocusHelper.validateAndFocus(formKey)) return;
    setLoading();
    await Future.delayed(const Duration(seconds: 1));
    setSuccess();
    subjectCtrl.clear();
    messageCtrl.clear();
    showSuccess(TKeys.ticketSubmittedSuccess.tr);
  }
}
