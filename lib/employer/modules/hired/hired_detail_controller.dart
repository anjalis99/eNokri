import 'package:get/get.dart';
import '../../core/base_controller.dart';
import '../../localization/translation_keys.dart';
import '../../models/hired_employer_model.dart';
import '../../repositories/hired_employer_repository.dart';
import 'hired_controller.dart';

class HiredDetailController extends BaseController {
  static HiredDetailController get to => Get.find();

  final _repo = HiredEmployerRepository();
  final item = Rxn<HiredEmployerModel>();

  late final String hireId;

  @override
  void onInit() {
    super.onInit();
    _parseArguments();
    if (item.value != null) {
      loadDetail(showLoading: false);
    } else {
      loadDetail();
    }
  }

  void _parseArguments() {
    final args = Get.arguments;
    if (args is Map) {
      var id = args['id']?.toString() ?? '';
      final preview = args['preview'];
      if (preview is HiredEmployerModel) {
        item.value = preview;
        if (id.isEmpty) id = preview.id;
        setSuccess();
      }
      hireId = id;
      return;
    }
    hireId = args?.toString() ?? '';
  }

  Future<void> loadDetail({bool showLoading = true}) async {
    if (hireId.isEmpty) {
      setError(TKeys.somethingWentWrong.tr);
      return;
    }
    if (showLoading) setLoading();
    try {
      final result = await _repo.getHiredEmployerDetail(hireId);
      if (result.success && result.data != null) {
        final current = item.value;
        item.value =
            current != null ? current.mergeWith(result.data!) : result.data;
        setSuccess();
        _syncListItem();
      } else if (item.value == null) {
        setError(
          result.message.isNotEmpty
              ? result.message
              : TKeys.somethingWentWrong.tr,
        );
      }
    } catch (e) {
      if (item.value == null) {
        handleException(e);
      }
    }
  }

  void _syncListItem() {
    final current = item.value;
    if (current == null) return;
    if (Get.isRegistered<HiredController>()) {
      Get.find<HiredController>().updateItemInList(current);
    }
  }
}
