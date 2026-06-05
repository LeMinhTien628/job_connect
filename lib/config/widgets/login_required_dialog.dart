import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:job_connect/config/constant/app_strings.dart';
import 'package:job_connect/config/enum/user_role.dart';

class LoginRequiredDialog extends StatelessWidget {
  final bool isLoggedIn;
  final VoidCallback? onLoginSuccess;

  const LoginRequiredDialog({
    super.key,
    this.isLoggedIn = false,
    this.onLoginSuccess,
  });

  static Future<void> show(BuildContext context,
      {bool isLoggedIn = false, VoidCallback? onLoginSuccess}) {
    return showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      barrierColor: Colors.black.withValues(alpha: 0.55),
      transitionDuration: const Duration(milliseconds: 320),
      pageBuilder: (_, __, ___) => const SizedBox.shrink(),
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutBack);

        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween(begin: 0.85, end: 1.0).animate(curved),
            child: LoginRequiredDialog(
              isLoggedIn: isLoggedIn,
              onLoginSuccess: onLoginSuccess,
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Dialog(
      elevation: 0,
      insetPadding: EdgeInsets.symmetric(horizontal: 30.w),
      backgroundColor: Colors.transparent,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22.r),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            decoration: BoxDecoration(
              color: theme.colorScheme.surface.withValues(alpha: 0.93),
              borderRadius: BorderRadius.circular(22.r),
              border: Border.all(
                color: theme.colorScheme.primary.withValues(alpha: 0.15),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.2),
                  blurRadius: 18.r,
                  offset: const Offset(0, 6),
                )
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                /// 🔵 HEADER
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(vertical: 26.h),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        theme.colorScheme.primary.withValues(alpha: 0.85),
                        theme.colorScheme.primary.withValues(alpha: 0.65),
                      ],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                  child: Column(
                    children: [
                      Container(
                        padding: EdgeInsets.all(18.w),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.9),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.15),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Icon(
                          Icons.lock_outline_rounded,
                          color: theme.colorScheme.primary,
                          size: 44.r,
                        ),
                      ),
                      SizedBox(height: 16.h),
                      Text(
                        'Yêu cầu đăng nhập',
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ],
                  ),
                ),

                /// 🔸 BODY
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 22.w, vertical: 20.h),
                  child: Column(
                    children: [
                      Text(
                        'Bạn cần đăng nhập để sử dụng đầy đủ các tính năng của ${AppStrings.appName}.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          height: 1.4,
                          color: theme.colorScheme.onSurface.withValues(alpha: 0.9),
                        ),
                      ),

                      SizedBox(height: 28.h),

                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: () {
                            context.pop();
                            context.push(
                              '/auth/login',
                              extra: { 'role': UserRole.candidate.name },
                            );
                            onLoginSuccess?.call();
                          },
                          style: FilledButton.styleFrom(
                            padding: EdgeInsets.symmetric(vertical: 14.h),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14.r),
                            ),
                            elevation: 4,
                          ),
                          icon: Icon(Icons.login_rounded, size: 20.r, color: theme.colorScheme.onPrimary),
                          label: Text(
                            'ĐĂNG NHẬP NGAY',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: theme.colorScheme.onPrimary,
                            ),
                          ),
                        ),
                      ),

                      SizedBox(height: 12.h),

                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text(
                          'ĐỂ SAU',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color:
                                theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.8),
                          ),
                        ),
                      )
                    ],
                  ),
                )
              ],
            ),
          ),
        ),
      ),
    );
  }
}
