import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class AIChatInputField extends StatelessWidget {
  final TextEditingController controller;
  final ThemeData theme;
  final Color primaryColor;
  final void Function(String)? onSubmitted;

  const AIChatInputField({
    super.key,
    required this.controller,
    required this.theme,
    required this.primaryColor,
    this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        hintText: 'Đặt câu hỏi cho AI...',
        hintStyle: theme.textTheme.bodyMedium?.copyWith(
          color: theme.hintColor.withValues(alpha: 0.7),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(25.r),
          borderSide: BorderSide(
            color: theme.dividerColor,
            width: 1.5.w,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(25.r),
          borderSide: BorderSide(
            color: theme.dividerColor.withValues(alpha: 0.7),
            width: 1.2.w,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(25.r),
          borderSide: BorderSide(
            color: primaryColor,
            width: 2.w,
          ),
        ),
        filled: true,
        fillColor:
            theme.colorScheme.surfaceVariant.withValues(alpha: 0.4),
        contentPadding: EdgeInsets.symmetric(
          horizontal: 20.w,
          vertical: 14.h,
        ),
        suffixIcon: IconButton(
          icon: Icon(
            Icons.clear_rounded,
            color: theme.iconTheme.color?.withValues(alpha: 0.6),
            size: 20.sp,
          ),
          onPressed: controller.clear,
          tooltip: "Xóa nội dung",
          padding: EdgeInsets.zero,
        ),
      ),
      minLines: 1,
      maxLines: 4,
      keyboardType: TextInputType.multiline,
      textCapitalization: TextCapitalization.sentences,
      textInputAction: TextInputAction.send,
      onSubmitted: onSubmitted,
      style: theme.textTheme.bodyLarge?.copyWith(
        fontSize: 16.sp,
        color: theme.colorScheme.onSurface,
        height: 1.4,
      ),
    );
  }
}