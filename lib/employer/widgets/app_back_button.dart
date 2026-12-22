import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../utils/app_navigator.dart';

/// Standard AppBar / toolbar back control.
/// Uses [AppNavigator.back] so the app never exits from this icon.
class AppBackButton extends StatelessWidget {
  final Color? color;
  final double? size;
  final dynamic result;

  const AppBackButton({
    super.key,
    this.color,
    this.size,
    this.result,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Back',
      icon: Icon(
        Icons.arrow_back_ios_new_rounded,
        size: size ?? 20.sp,
        color: color,
      ),
      onPressed: () {
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop(result);
          return;
        }
        AppNavigator.back(result: result);
      },
    );
  }
}
