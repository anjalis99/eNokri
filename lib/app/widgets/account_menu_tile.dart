import 'package:flutter/material.dart';

import '../themes/app_colors.dart';

class AccountMenuTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color iconColor;
  final bool showArrow;
  final bool grouped;
  final VoidCallback? onTap;

  const AccountMenuTile({
    required this.icon,
    required this.title,
    this.iconColor = AppColors.primary,
    this.showArrow = true,
    this.grouped = false,
    this.onTap,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(grouped ? 0 : 14),
      side: grouped ? BorderSide.none : const BorderSide(color: Color(0xFFF0F0F0)),
    );
    return Material(
      color: grouped ? Colors.transparent : Colors.white,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 14, vertical: grouped ? 8 : 12),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 20, color: iconColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textDark,
                  ),
                ),
              ),
              if (showArrow)
                const Icon(
                  Icons.chevron_right,
                  size: 20,
                  color: AppColors.textLabel,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
