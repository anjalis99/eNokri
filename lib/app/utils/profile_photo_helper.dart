import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';

import '../themes/app_colors.dart';
import '../utils/app_utils.dart';

/// Pick profile photo then force crop before upload/save.
class ProfilePhotoHelper {
  ProfilePhotoHelper._();

  static final ImagePicker _picker = ImagePicker();

  /// Opens camera/gallery, then square crop UI. Returns cropped path or null.
  static Future<String?> pickAndCrop({
    required ImageSource source,
    bool closeSheetFirst = false,
  }) async {
    if (closeSheetFirst) {
      Get.back();
      // Let bottom sheet close before launching picker/cropper.
      await Future<void>.delayed(const Duration(milliseconds: 280));
    }

    try {
      final picked = await _picker.pickImage(
        source: source,
        imageQuality: 90,
        maxWidth: 2048,
        maxHeight: 2048,
      );
      if (picked == null) return null;

      final cropped = await ImageCropper().cropImage(
        sourcePath: picked.path,
        aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
        compressFormat: ImageCompressFormat.jpg,
        compressQuality: 85,
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'crop_photo'.tr,
            toolbarColor: AppColors.primary,
            toolbarWidgetColor: Colors.white,
            statusBarLight: false,
            backgroundColor: Colors.black,
            activeControlsWidgetColor: AppColors.primary,
            initAspectRatio: CropAspectRatioPreset.square,
            lockAspectRatio: true,
            hideBottomControls: false,
            cropStyle: CropStyle.circle,
            aspectRatioPresets: const [CropAspectRatioPreset.square],
          ),
          IOSUiSettings(
            title: 'crop_photo'.tr,
            aspectRatioLockEnabled: true,
            resetAspectRatioEnabled: false,
            rotateButtonsHidden: false,
            aspectRatioPickerButtonHidden: true,
            cropStyle: CropStyle.circle,
            aspectRatioPresets: const [CropAspectRatioPreset.square],
          ),
        ],
      );

      // Crop cancelled → do not use uncropped image
      if (cropped == null || cropped.path.isEmpty) return null;
      return cropped.path;
    } catch (e) {
      AppUtils.showError(
        e.toString().isNotEmpty
            ? e.toString()
            : 'crop_failed'.tr,
      );
      return null;
    }
  }
}
