import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:job_connect/config/constant/app_colors.dart';
import 'package:job_connect/config/utils/snackbar_app.dart';
import 'package:job_connect/config/widgets/button_primary_gradient.dart';
import 'package:job_connect/config/widgets/custom_app_bar_title_large.dart';
import 'package:job_connect/config/widgets/custom_pass_field_with_label.dart';
import 'package:job_connect/config/widgets/overlay_loading.dart';
import 'package:job_connect/config/widgets/unfocus_widget.dart';
import 'package:provider/provider.dart';
import 'package:job_connect/features/auth/viewmodel/auth_view_model.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _oldPasswordCon = TextEditingController();
  final TextEditingController _newPasswordCon = TextEditingController();
  final TextEditingController _confirmPasswordCon = TextEditingController();
  
  bool _isObscureOldPassword = true;
  bool _isObscureNewPassword = true;
  bool _isObscureConfirmPassword = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _oldPasswordCon.dispose();
    _newPasswordCon.dispose();
    _confirmPasswordCon.dispose();
    super.dispose();
  }

  Future<void> _onChangePassword() async {
    if (!_formKey.currentState!.validate()) return;

    final authVM = context.read<AuthViewModel>();

    setState(() => _isLoading = true);

    await authVM.changePassword(
      oldPassword: _oldPasswordCon.text.trim(),
      newPassword: _newPasswordCon.text.trim(),
      confirmPassword: _confirmPasswordCon.text.trim(),
    );

    setState(() => _isLoading = false);

    if (!mounted) return;

    if (authVM.isSuccess) {
      SnackbarApp.show(
        context,
        title: 'Thành công',
        message: 'Đổi mật khẩu thành công!',
        backgroundColor: BackgroundColors.backgroundSuccessPrimary,
      );
      // Xóa các field sau khi thành công
      _oldPasswordCon.clear();
      _newPasswordCon.clear();
      _confirmPasswordCon.clear();
      // Quay lại màn hình trước
      context.pop();
    } else {
      SnackbarApp.show(
        context,
        title: 'Lỗi',
        message: authVM.errorMessage ?? 'Không thể đổi mật khẩu. Vui lòng thử lại.',
        backgroundColor: BackgroundColors.backgroundErrorPrimary,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return OverlayLoading(
      isLoading: _isLoading,
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: const CustomAppbarTitleLarge(title: "Đổi mật khẩu"),
        body: UnfocusWidget(
          child: SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(24.w),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(height: 20.h),
                    // Icon
                    Center(
                      child: Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: theme.colorScheme.primary.withValues(alpha: 0.3),
                              blurRadius: 10.r,
                              spreadRadius: 1.r,
                            ),
                          ],
                        ),
                        child: CircleAvatar(
                          radius: 45.r,
                          backgroundColor: theme.colorScheme.primary,
                          child: Icon(
                            Icons.lock_outline_rounded,
                            size: 50.sp,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: 24.h),
                    
                    // Title
                    Text(
                      'Đổi mật khẩu',
                      style: theme.textTheme.titleMedium!.copyWith(
                        fontSize: 28.sp,
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.primary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: 12.h),
                    
                    // Description
                    Text(
                      'Nhập mật khẩu hiện tại và mật khẩu mới để đổi mật khẩu tài khoản của bạn.',
                      style: theme.textTheme.titleSmall!.copyWith(
                        fontSize: 15.sp,
                        fontWeight: FontWeight.w400,
                        color: TextColors.textDefaultPrimary.withValues(alpha: 0.6),
                      ),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: 32.h),
                    
                    // Mật khẩu cũ
                    CustomPassFieldWithLabel(
                      isObscure: _isObscureOldPassword,
                      controller: _oldPasswordCon,
                      label: 'Mật khẩu hiện tại',
                      hintText: 'Nhập mật khẩu hiện tại',
                      fillColor: theme.colorScheme.primary.withValues(alpha: 0.05),
                      prefixIconColor: theme.colorScheme.primary,
                      borderColor: theme.colorScheme.primary.withValues(alpha: 0.3),
                      borderRadius: 16.r,
                      onToggleVisibility: () {
                        setState(() => _isObscureOldPassword = !_isObscureOldPassword);
                      },
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Vui lòng nhập mật khẩu hiện tại';
                        }
                        return null;
                      },
                    ),
                    SizedBox(height: 16.h),
                    
                    // Mật khẩu mới
                    CustomPassFieldWithLabel(
                      isObscure: _isObscureNewPassword,
                      controller: _newPasswordCon,
                      label: 'Mật khẩu mới',
                      hintText: 'Nhập mật khẩu mới',
                      fillColor: theme.colorScheme.primary.withValues(alpha: 0.05),
                      prefixIconColor: theme.colorScheme.primary,
                      borderColor: theme.colorScheme.primary.withValues(alpha: 0.3),
                      borderRadius: 16.r,
                      onToggleVisibility: () {
                        setState(() => _isObscureNewPassword = !_isObscureNewPassword);
                      },
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Vui lòng nhập mật khẩu mới';
                        }
                        if (value.length < 6) {
                          return 'Mật khẩu phải có ít nhất 6 ký tự';
                        }
                        if (value == _oldPasswordCon.text.trim()) {
                          return 'Mật khẩu mới phải khác mật khẩu hiện tại';
                        }
                        return null;
                      },
                    ),
                    SizedBox(height: 16.h),
                    
                    // Xác nhận mật khẩu mới
                    CustomPassFieldWithLabel(
                      isObscure: _isObscureConfirmPassword,
                      controller: _confirmPasswordCon,
                      label: 'Xác nhận mật khẩu mới',
                      hintText: 'Nhập lại mật khẩu mới',
                      fillColor: theme.colorScheme.primary.withValues(alpha: 0.05),
                      prefixIconColor: theme.colorScheme.primary,
                      borderColor: theme.colorScheme.primary.withValues(alpha: 0.3),
                      borderRadius: 16.r,
                      onToggleVisibility: () {
                        setState(() => _isObscureConfirmPassword = !_isObscureConfirmPassword);
                      },
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Vui lòng nhập lại mật khẩu';
                        }
                        if (value != _newPasswordCon.text.trim()) {
                          return 'Mật khẩu không khớp';
                        }
                        return null;
                      },
                    ),
                    SizedBox(height: 32.h),
                    
                    // Button đổi mật khẩu
                    ButtonPrimaryGradient(
                      text: 'ĐỔI MẬT KHẨU',
                      onPressed: _onChangePassword,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
