import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../themes/app_colors.dart';

class GenderSelector extends StatelessWidget {
  final String selected;
  final ValueChanged<String> onChanged;

  static const _options = ['Male', 'Female', 'Other'];

  const GenderSelector({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  String _genderLabel(String g) {
    switch (g) {
      case 'Male':
        return 'male'.tr;
      case 'Female':
        return 'female'.tr;
      default:
        return 'other'.tr;
    }
  }

  IconData _genderIcon(String g) {
    switch (g) {
      case 'Male':
        return Icons.male;
      case 'Female':
        return Icons.female;
      default:
        return Icons.transgender;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: _options.map((g) {
        final isActive = selected == g;
        return Expanded(
          child: GestureDetector(
            onTap: () => onChanged(g),
            child: Container(
              margin: EdgeInsets.only(
                right: g != 'Other' ? 10 : 0,
              ),
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: isActive ? AppColors.primary : AppColors.border,
                  width: isActive ? 1.5 : 1,
                ),
              ),
              alignment: Alignment.center,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    _genderIcon(g),
                    size: 18,
                    color: isActive ? AppColors.primary : AppColors.textGray,
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      _genderLabel(g),
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color:
                            isActive ? AppColors.primary : AppColors.textGray,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
