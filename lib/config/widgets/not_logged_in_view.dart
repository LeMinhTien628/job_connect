import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:job_connect/config/widgets/button_primary_gradient.dart';

class NotLoggedInView extends StatelessWidget {
  final String title;
  final String subtitle;
  final String buttonText;
  final IconData icon;
  final VoidCallback onLoginPressed;

  const NotLoggedInView({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onLoginPressed,
    this.buttonText = "Đăng nhập",
    this.icon = Icons.lock_person_outlined,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(20.w),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.grey.withValues(alpha: 0.95),
            Colors.grey.withValues(alpha: 0.75),
            Colors.grey.withValues(alpha: 0.55),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeOutBack,
              padding: EdgeInsets.all(18.w),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.15),
              ),
              child: Icon(
                icon,
                size: 80.sp,
                color: Colors.white,
              ),
            ),

            SizedBox(height: 24.h),

            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 22.sp,
                shadows: [
                  Shadow(
                    blurRadius: 6.r,
                    color: Colors.black26,
                    offset: Offset(0, 2.h),
                  ),
                ],
              ),
            ),

            SizedBox(height: 12.h),

            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: Colors.white.withValues(alpha: 0.9),
                height: 1.5,
                fontSize: 14.sp,
              ),
            ),

            SizedBox(height: 30.h),

            Padding(
              padding: EdgeInsets.symmetric(horizontal: 40.w),
              child: ButtonPrimaryGradient(
                text: buttonText, 
                onPressed: onLoginPressed,
              )
            ),
          ],
        ),
      ),
    );
  }
}
