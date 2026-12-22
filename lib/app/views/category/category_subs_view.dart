import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/category_jobs_controller.dart';
import '../../controllers/category_subs_controller.dart';
import '../../routes/app_pages.dart';
import '../../themes/app_colors.dart';
import '../../utils/app_utils.dart';

class CategorySubsView extends GetView<CategorySubsController> {
  const CategorySubsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // App Bar
            Row(
              children: [
                IconButton(
                  padding: const EdgeInsets.all(16),
                  icon: const Icon(Icons.chevron_left,
                      color: AppColors.textDark, size: 28),
                  onPressed: AppUtils.safeBack,
                ),
                Expanded(
                  child: Center(
                    child: Obx(() => Text(
                          controller.categoryName.value,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textDark,
                          ),
                        )),
                  ),
                ),
                const SizedBox(width: 56),
              ],
            ),

            const SizedBox(height: 12),

            // Subcategory list
            Expanded(
              child: Obx(
                () => controller.subcategories.isEmpty
                    ? Center(
                        child: Text(
                          'no_subcategory_found'.tr,
                          style: const TextStyle(
                            fontSize: 15,
                            color: AppColors.textGray,
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        itemCount: controller.subcategories.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 16),
                        itemBuilder: (_, i) {
                          final sub = controller.subcategories[i];
                          return _SubcategoryTile(
                            name: sub.name,
                            index: i,
                            onTap: () {
                              Get.delete<CategoryJobsController>(force: true);
                              Get.toNamed(
                                Routes.categoryJobs,
                                arguments: {
                                  'categoryId': controller.categoryId.value,
                                  'subcategoryId': sub.id,
                                  'subcategory': sub.name,
                                  'category': controller.categoryName.value,
                                  'categoryName':
                                      controller.categoryName.value,
                                },
                              );
                            },
                          );
                        },
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SubcategoryTile extends StatelessWidget {
  final String name;
  final int index;
  final VoidCallback onTap;

  const _SubcategoryTile({
    required this.name,
    required this.onTap,
    this.index = 0,
  });

  static const List<int> _bgColors = [
    0xFFEBF3FF, 0xFFE6F9F0, 0xFFFFF8E1,
    0xFFEDE7F6, 0xFFFFE4E0, 0xFFE8F5E9,
    0xFFFFF3E0, 0xFFE3F2FD,
  ];
  static const List<int> _iconColors = [
    0xFF2456AE, 0xFF1B8A5A, 0xFFE67E22,
    0xFF5E35B1, 0xFFE53935, 0xFF2E7D32,
    0xFFF57C00, 0xFF1565C0,
  ];

  @override
  Widget build(BuildContext context) {
    final bgColor = Color(_bgColors[index % _bgColors.length]);
    final iconColor = Color(_iconColors[index % _iconColors.length]);
    final firstLetter = name.isNotEmpty ? name[0].toUpperCase() : '?';

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE8E8E8)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x08000000),
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // Icon box with first letter
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Center(
                child: Text(
                  firstLetter,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: iconColor,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),

            // Name
            Expanded(
              child: Text(
                name,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
            ),

            // Chevron
            const Icon(Icons.chevron_right, color: AppColors.textGray, size: 22),
          ],
        ),
      ),
    );
  }
}
