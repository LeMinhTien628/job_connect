import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:job_connect/config/constant/app_strings.dart';
import 'package:job_connect/config/utils/snackbar_app.dart';
import 'package:job_connect/config/constant/app_colors.dart';
import 'package:job_connect/config/widgets/custom_app_bar_title_large.dart';
import 'package:job_connect/config/widgets/custom_submit_button.dart';
import 'package:job_connect/config/widgets/custom_text_field_with_label.dart';
import 'package:url_launcher/url_launcher.dart';

class FeedbackScreen extends StatefulWidget {
  const FeedbackScreen({super.key});

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  final _formKey = GlobalKey<FormState>();
  final _subjectController = TextEditingController();
  final _messageController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _subjectController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _sendFeedback() async {
    if (_formKey.currentState?.validate() != true) {
      return;
    }

    setState(() => _isSubmitting = true);

    final subject = _subjectController.text.trim();
    final message = _messageController.text.trim();

    // Tạo email URI với subject và body
    final Uri emailUri = Uri(
      scheme: 'mailto',
      path: 'huitwork@gmail.com',
      queryParameters: {
        'subject': subject.isEmpty ? 'Phản hồi từ ${AppStrings.appName}' : subject,
        'body': message.isEmpty ? 'Xin chào,\n\n' : message,
      },
    );

    try {
      if (await canLaunchUrl(emailUri)) {
        await launchUrl(emailUri);
        if (mounted) {
          SnackbarApp.show(
            context,
            title: 'Thành công',
            message: 'Đang mở ứng dụng email...',
            backgroundColor: BackgroundColors.backgroundSuccessPrimary,
          );
          // Quay lại màn hình trước sau 1 giây
          Future.delayed(const Duration(seconds: 1), () {
            if (mounted) {
              Navigator.of(context).pop();
            }
          });
        }
      } else {
        if (mounted) {
          SnackbarApp.show(
            context,
            title: 'Lỗi',
            message: 'Không thể mở ứng dụng email. Vui lòng kiểm tra lại cài đặt.',
            backgroundColor: BackgroundColors.backgroundErrorPrimary,
          );
        }
      }
    } catch (e) {
      if (mounted) {
        SnackbarApp.show(
          context,
          title: 'Lỗi',
          message: 'Không thể gửi email: ${e.toString()}',
          backgroundColor: BackgroundColors.backgroundErrorPrimary,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: CustomAppbarTitleLarge(
        title: "Gửi phản hồi",
        backgroundColor: theme.primaryColor,
        isShape: true,
        textColor: Colors.white,
        iconColor: Colors.white,
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: EdgeInsets.all(24.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(height: 20.h),
                // Logo icon ở giữa
                CircleAvatar(
                  radius: 45.r,
                  backgroundColor: BackgroundColors.backgroundBrandPrimary,
                  child: Icon(
                    Icons.feedback_rounded,
                    size: 50.sp,
                    color: IconColors.iconBrandOnbrand,
                  ),
                ),
                SizedBox(height: 24.h),

                // Title
                Text(
                  'Gửi phản hồi',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontSize: 28.sp,
                    fontWeight: FontWeight.w600,
                    color: TextColors.textBrandPrimary,
                  ),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 12.h),

                // Description
                Text(
                  'Chúng tôi rất mong nhận được phản hồi từ bạn để cải thiện ứng dụng.',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontSize: 15.sp,
                    fontWeight: FontWeight.w600,
                    color: TextColors.textDefaultPrimary.withValues(alpha: 0.5),
                  ),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 32.h),

                CustomTextFieldWithLabel(
                  controller: _subjectController,
                  label: 'Tiêu đề',
                  icon: Icons.subject_rounded,
                  hintText: 'Nhập tiêu đề phản hồi (tùy chọn)',
                  labelTextColor: theme.hintColor.withValues(alpha: 0.5),
                  fillColor: theme.colorScheme.primary.withValues(alpha: 0.05),
                  prefixIconColor: theme.colorScheme.primary,
                  borderColor: theme.colorScheme.primary.withValues(alpha: 0.3),
                  borderRadius: 16.r,
                ),
                SizedBox(height: 16.h),

                TextFormField(
                  controller: _messageController,
                  maxLines: 8,
                  minLines: 5,
                  style: TextStyle(
                    color: theme.textTheme.bodyLarge?.color,
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w400,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Nhập nội dung phản hồi của bạn...',
                    hintStyle: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.hintColor.withValues(alpha: 0.5),
                      fontSize: 16.sp,
                    ),
                    labelText: 'Nội dung phản hồi *',
                    labelStyle: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.primary,
                      fontSize: 16.sp,
                    ),
                    prefixIcon: Icon(
                      Icons.feedback_rounded,
                      size: 20.sp,
                      color: theme.colorScheme.primary,
                    ),
                    prefixIconColor: theme.colorScheme.primary,
                    filled: true,
                    fillColor: theme.colorScheme.primary.withValues(alpha: 0.05),
                    contentPadding: EdgeInsets.symmetric(
                      vertical: 16.h,
                      horizontal: 16.w,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16.r),
                      borderSide: BorderSide(
                        color: theme.colorScheme.primary.withValues(alpha: 0.3),
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16.r),
                      borderSide: BorderSide(
                        color: theme.colorScheme.primary.withValues(alpha: 0.3),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16.r),
                      borderSide: BorderSide(
                        color: theme.primaryColor,
                        width: 2.w,
                      ),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Vui lòng nhập nội dung phản hồi';
                    }
                    if (value.trim().length < 10) {
                      return 'Nội dung phản hồi phải có ít nhất 10 ký tự';
                    }
                    return null;
                  },
                ),
                SizedBox(height: 32.h),

                CustomSubmitButton(
                  isLoading: _isSubmitting,
                  onPressed: _sendFeedback,
                  label: 'GỬI PHẢN HỒI',
                  icon: Icons.send_rounded,
                ),
                SizedBox(height: 20.h),

                Container(
                  padding: EdgeInsets.all(16.w),
                  decoration: BoxDecoration(
                    color: theme.cardColor,
                    borderRadius: BorderRadius.circular(16.r),
                    border: Border.all(
                      color: theme.primaryColor.withValues(alpha: 0.2),
                      width: 1.5.w,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: theme.primaryColor.withValues(alpha: 0.1),
                        blurRadius: 8.r,
                        offset: Offset(0, 2.h),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: EdgeInsets.all(8.w),
                        decoration: BoxDecoration(
                          color: theme.primaryColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8.r),
                        ),
                        child: Icon(
                          Icons.info_outline_rounded,
                          color: theme.primaryColor,
                          size: 22.sp,
                        ),
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Email hỗ trợ',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.primary,
                                fontWeight: FontWeight.w600,
                                fontSize: 14.sp,
                              ),
                            ),
                            SizedBox(height: 4.h),
                            Text(
                              'huitwork@gmail.com',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.hintColor,
                                fontSize: 13.sp,
                              ),
                            ),
                          ],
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

