import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class IconChip extends StatelessWidget {
  final IconData icon;
  final Color color;
  final bool isHighlighted;
  final double size;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onPressed;

  const IconChip({
    super.key,
    required this.icon,
    required this.color,
    this.isHighlighted = false,
    this.size = 16,
    this.padding,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final chipContent = Container(
      padding: padding ?? EdgeInsets.all(6.w),
      decoration: BoxDecoration(
        color: isHighlighted
            ? color.withValues(alpha: 0.15)
            : theme.dividerColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(
          color: color.withValues(alpha: 0.4),
          width: 1.w,
        ),
      ),
      child: Icon(
        icon,
        size: size.sp,
        color: isHighlighted
            ? color
            : theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.8),
      ),
    );

    if (onPressed != null) {
      return InkWell(
        borderRadius: BorderRadius.circular(20.r),
        onTap: onPressed,
        child: chipContent,
      );
    }

    return chipContent;
  }
}