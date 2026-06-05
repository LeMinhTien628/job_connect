import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:job_connect/config/constant/app_images.dart';
import 'package:job_connect/config/constant/app_strings.dart';

class AiChatMessage extends StatelessWidget {
  final String message;
  final bool isUser;
  final bool hasOptions;
  final List<String> options;
  final Function(String)? onOptionTap;
  final bool isOptionMessage;
  final Color? primaryColor; // Màu theo role

  const AiChatMessage({
    super.key,
    required this.message,
    required this.isUser,
    this.hasOptions = false,
    this.options = const [],
    this.onOptionTap,
    this.isOptionMessage = false,
    this.primaryColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;
    final effectivePrimaryColor = primaryColor ?? theme.primaryColor;

    final userBubbleColor = effectivePrimaryColor;
    final botBubbleColor =
        isDarkMode ? const Color(0xFF3A3A3C) : Colors.white;
    final botTextColor = isDarkMode
        ? Colors.white.withValues(alpha: 0.9)
        : theme.textTheme.bodyLarge?.color ?? Colors.black87;
    final optionBubbleColor = effectivePrimaryColor.withValues(alpha: 0.15);
    final optionTextColor = effectivePrimaryColor;

    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8.h),
      child: Column(
        crossAxisAlignment:
            isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          if (!isUser)
            Padding(
              padding: EdgeInsets.only(
                left: 0,
                bottom: 6.h,
                right: 0,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 15.r,
                    backgroundColor: effectivePrimaryColor.withValues(alpha: 0.1),
                    child: Image.asset(
                      AppImages.ai,
                      height: 19.h,
                      errorBuilder: (ctx, err, _) => Icon(
                        Icons.android_rounded,
                        size: 17.sp,
                        color: effectivePrimaryColor,
                      ),
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Text(
                    'AI ${AppStrings.appName}',
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      fontSize: 12.sp,
                      color: theme.colorScheme.onSurfaceVariant
                          .withValues(alpha: 0.8),
                    ),
                  ),
                ],
              ),
            ),
          Align(
            alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.78,
              ),
              margin: EdgeInsets.only(
                left: isUser ? (MediaQuery.of(context).size.width * 0.18) : 0,
                right: isUser ? 0 : (MediaQuery.of(context).size.width * 0.18),
                top: isUser && !isOptionMessage ? 4.h : 0,
              ),
              padding: EdgeInsets.symmetric(vertical: 12.h, horizontal: 16.w),
              decoration: BoxDecoration(
                color: isUser
                    ? (isOptionMessage ? optionBubbleColor : userBubbleColor)
                    : botBubbleColor,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(20.r),
                  topRight: Radius.circular(20.r),
                  bottomLeft: isUser ? Radius.circular(20.r) : Radius.circular(5.r),
                  bottomRight: isUser ? Radius.circular(5.r) : Radius.circular(20.r),
                ),
                boxShadow: [
                  BoxShadow(
                    color: theme.shadowColor.withValues(
                      alpha: isUser ? 0.12 : 0.08,
                    ),
                    blurRadius: 10.r,
                    offset: Offset(0, 4.h),
                  ),
                ],
              ),
              child: Text(
                message,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: isUser
                      ? (isOptionMessage ? optionTextColor : Colors.white)
                      : botTextColor,
                  fontSize: 16.sp,
                  height: 1.45,
                  fontWeight: isUser && isOptionMessage
                      ? FontWeight.w500
                      : FontWeight.normal,
                ),
              ),
            ),
          ),
          if (hasOptions && options.isNotEmpty && !isUser)
            Container(
              margin: EdgeInsets.only(
                top: 14.h,
                left: 0,
                right: 0,
                bottom: 6.h,
              ),
              alignment: Alignment.centerLeft,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.symmetric(horizontal: 0),
                child: Row(
                  children: options.map((option) {
                    return Padding(
                      padding: EdgeInsets.only(right: 10.w),
                      child: ActionChip(
                        label: Text(option),
                        onPressed: () => onOptionTap?.call(option),
                        backgroundColor: effectivePrimaryColor.withValues(alpha: 0.15),
                        labelStyle: theme.textTheme.labelMedium?.copyWith(
                          color: effectivePrimaryColor,
                          fontWeight: FontWeight.w600,
                          fontSize: 13.5.sp,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18.r),
                          side: BorderSide(
                            color: effectivePrimaryColor.withValues(alpha: 0.4),
                            width: 1.2.w,
                          ),
                        ),
                        padding: EdgeInsets.symmetric(
                          horizontal: 14.w,
                          vertical: 8.h,
                        ),
                        elevation: 1,
                        pressElevation: 3,
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
        ],
      ),
    );
  }
}