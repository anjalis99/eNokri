import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shimmer/shimmer.dart';
import '../theme/app_colors.dart';

class ShimmerLoader extends StatelessWidget {
  final double width;
  final double height;
  final double borderRadius;

  const ShimmerLoader({
    super.key,
    this.width = double.infinity,
    required this.height,
    this.borderRadius = 8,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Shimmer.fromColors(
      baseColor: isDark ? const Color(0xFF2D3748) : const Color(0xFFE2E8F0),
      highlightColor: isDark ? const Color(0xFF4A5568) : const Color(0xFFF7FAFC),
      child: Container(
        width: width,
        height: height.h,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(borderRadius.r),
        ),
      ),
    );
  }
}

class JobCardShimmer extends StatelessWidget {
  const JobCardShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: 12.h),
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ShimmerLoader(width: 48.w, height: 48, borderRadius: 12),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShimmerLoader(height: 14, borderRadius: 4),
                    SizedBox(height: 6.h),
                    ShimmerLoader(width: 120.w, height: 12, borderRadius: 4),
                  ],
                ),
              ),
              ShimmerLoader(width: 60.w, height: 24, borderRadius: 12),
            ],
          ),
          SizedBox(height: 12.h),
          Row(
            children: [
              ShimmerLoader(width: 80.w, height: 28, borderRadius: 8),
              SizedBox(width: 8.w),
              ShimmerLoader(width: 80.w, height: 28, borderRadius: 8),
              SizedBox(width: 8.w),
              ShimmerLoader(width: 80.w, height: 28, borderRadius: 8),
            ],
          ),
        ],
      ),
    );
  }
}

class ListShimmer extends StatelessWidget {
  final int count;
  final Widget shimmerItem;

  const ListShimmer({
    super.key,
    this.count = 5,
    required this.shimmerItem,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      itemCount: count,
      itemBuilder: (_, __) => shimmerItem,
    );
  }
}
