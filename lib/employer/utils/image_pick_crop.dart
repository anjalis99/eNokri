import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';

import '../theme/app_colors.dart';

/// Pick an image then open a crop screen before returning the file.
class ImagePickCrop {
  ImagePickCrop._();

  static final _picker = ImagePicker();

  /// Gallery/camera pick → square crop → [File], or null if cancelled.
  static Future<File?> pickAndCrop({
    required ImageSource source,
    String title = 'Crop Photo',
    bool circle = true,
    int imageQuality = 85,
    int maxWidth = 800,
    int maxHeight = 800,
  }) async {
    final picked = await _picker.pickImage(
      source: source,
      imageQuality: imageQuality,
    );
    if (picked == null) return null;

    return crop(
      sourcePath: picked.path,
      title: title,
      circle: circle,
      compressQuality: imageQuality,
      maxWidth: maxWidth,
      maxHeight: maxHeight,
    );
  }

  static Future<File?> crop({
    required String sourcePath,
    String title = 'Crop Photo',
    bool circle = true,
    int compressQuality = 85,
    int maxWidth = 800,
    int maxHeight = 800,
  }) async {
    final cropStyle = circle ? CropStyle.circle : CropStyle.rectangle;
    final cropped = await ImageCropper().cropImage(
      sourcePath: sourcePath,
      aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
      maxWidth: maxWidth,
      maxHeight: maxHeight,
      compressFormat: ImageCompressFormat.jpg,
      compressQuality: compressQuality,
      uiSettings: [
        AndroidUiSettings(
          toolbarTitle: title,
          toolbarColor: AppColors.primary,
          statusBarLight: false,
          toolbarWidgetColor: Colors.white,
          activeControlsWidgetColor: AppColors.primary,
          initAspectRatio: CropAspectRatioPreset.square,
          lockAspectRatio: true,
          hideBottomControls: false,
          cropStyle: cropStyle,
          aspectRatioPresets: const [CropAspectRatioPreset.square],
        ),
        IOSUiSettings(
          title: title,
          aspectRatioLockEnabled: true,
          resetAspectRatioEnabled: false,
          aspectRatioPickerButtonHidden: true,
          cropStyle: cropStyle,
          aspectRatioPresets: const [CropAspectRatioPreset.square],
        ),
      ],
    );
    if (cropped == null) return null;
    return File(cropped.path);
  }
}
