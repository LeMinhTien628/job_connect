import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class HeaderCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String author;
  final String? thumbnailUrl;
  final Color? titleColor;
  final List<Color>? gradientColors;

  const HeaderCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.author,
    this.thumbnailUrl,
    this.titleColor,
    this.gradientColors,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final defaultGradient = [
      Colors.blue.shade50,
      Colors.blue.shade100,
    ];
    final colors = gradientColors ?? defaultGradient;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20.r),
        gradient: LinearGradient(
          colors: colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: colors.first.withValues(alpha: 0.2),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(16.w),
        child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14.r),
            child: thumbnailUrl != null
                ? Image.network(
                    thumbnailUrl!,
                    width: 64.w,
                    height: 64.w,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _thumbFallback(),
                  )
                : _thumbFallback(),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(
                        fontSize: 12.sp,
                        color: titleColor ?? theme.colorScheme.primary,
                        fontWeight: FontWeight.w700)),
                SizedBox(height: 4.h),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style:
                      TextStyle(fontSize: 15.sp, fontWeight: FontWeight.w600),
                ),
                SizedBox(height: 6.h),
                Row(
                  children: [
                    Icon(Icons.person_rounded,
                        size: 14.sp, color: theme.hintColor),
                    SizedBox(width: 4.w),
                    Text(
                      author,
                      style: TextStyle(
                        fontSize: 12.sp,
                        color: theme.hintColor,
                      ),
                    ),
                  ],
                )
              ],
            ),
          )
        ],
        ),
      ),
    );
  }

  Widget _thumbFallback() => Container(
    width: 64.w,
    height: 64.w,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(14.r),
      gradient: const LinearGradient(
        colors: [Color(0xFFDEE8FF), Color(0xFFD6FFF3)],
      ),
    ),
    child: Icon(Icons.article_rounded, size: 28.sp, color: Colors.black54),
  );
}
