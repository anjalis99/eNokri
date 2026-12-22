import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/info_page_controller.dart';
import '../../themes/app_colors.dart';
import '../../utils/app_utils.dart';

class FaqView extends GetView<InfoPageController> {
  const FaqView({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        backgroundColor:
            isDark ? AppColors.darkSurface : AppColors.screenBackground,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 20,
            color: isDark ? AppColors.darkOnSurface : AppColors.textDark,
          ),
          onPressed: AppUtils.safeBack,
        ),
        title: Text(
          'faq_menu'.tr,
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: isDark ? AppColors.darkOnSurface : AppColors.textDark,
          ),
        ),
        centerTitle: true,
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          );
        }

        if (controller.errorMessage.value.isNotEmpty &&
            !controller.dataLoaded.value) {
          return _buildError(controller.errorMessage.value, isDark);
        }

        final faqs = controller.faqs;

        if (faqs.isEmpty) {
          return Center(
            child: Text(
              'no_faqs'.tr,
              style: TextStyle(
                fontSize: 15,
                color: isDark ? AppColors.darkOnSurface : AppColors.textGray,
              ),
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          itemCount: faqs.length,
          itemBuilder: (context, i) {
            final faq = faqs[i];
            return _FaqCard(
              question: faq['question']?.toString() ?? '',
              answer: faq['answer']?.toString() ?? '',
              index: i + 1,
              isDark: isDark,
            );
          },
        );
      }),
    );
  }

  Widget _buildError(String message, bool isDark) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.wifi_off_rounded,
              size: 52,
              color: isDark
                  ? AppColors.darkOnSurface.withOpacity(0.3)
                  : AppColors.textGray.withOpacity(0.4),
            ),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                color: isDark ? AppColors.darkOnSurface : AppColors.textGray,
              ),
            ),
            const SizedBox(height: 20),
            TextButton(
              onPressed: controller.fetchSettings,
              style: TextButton.styleFrom(
                backgroundColor: AppColors.primary.withOpacity(0.1),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
              child: Text(
                'retry'.tr,
                style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FaqCard extends StatefulWidget {
  final String question;
  final String answer;
  final int index;
  final bool isDark;

  const _FaqCard({
    required this.question,
    required this.answer,
    required this.index,
    required this.isDark,
  });

  @override
  State<_FaqCard> createState() => _FaqCardState();
}

class _FaqCardState extends State<_FaqCard>
    with SingleTickerProviderStateMixin {
  bool _expanded = false;
  late final AnimationController _animCtrl;
  late final Animation<double> _rotateTween;
  late final Animation<double> _expandTween;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    );
    _rotateTween =
        Tween<double>(begin: 0, end: 0.5).animate(CurvedAnimation(
      parent: _animCtrl,
      curve: Curves.easeInOut,
    ));
    _expandTween =
        CurvedAnimation(parent: _animCtrl, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    super.dispose();
  }

  void _toggle() {
    setState(() => _expanded = !_expanded);
    _expanded ? _animCtrl.forward() : _animCtrl.reverse();
  }

  @override
  Widget build(BuildContext context) {
    final cardColor =
        widget.isDark ? AppColors.darkSurface : AppColors.background;
    final questionColor =
        widget.isDark ? AppColors.darkOnSurface : AppColors.textDark;
    final answerColor = widget.isDark
        ? AppColors.darkOnSurface.withOpacity(0.72)
        : AppColors.textLabel;
    final dividerColor = widget.isDark
        ? Colors.white.withOpacity(0.08)
        : const Color(0xFFF0F0F0);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: widget.isDark
                ? Colors.black.withOpacity(0.2)
                : Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: _toggle,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Number badge
                    Container(
                      width: 28,
                      height: 28,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${widget.index}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        widget.question,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: questionColor,
                          height: 1.4,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    RotationTransition(
                      turns: _rotateTween,
                      child: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 22,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
                SizeTransition(
                  sizeFactor: _expandTween,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 12),
                      Divider(height: 1, color: dividerColor),
                      const SizedBox(height: 12),
                      Text(
                        widget.answer,
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.65,
                          color: answerColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
