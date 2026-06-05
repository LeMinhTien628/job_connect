import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:job_connect/config/widgets/custom_app_bar_title_large.dart';

class CVHelpScreen extends StatelessWidget {
  const CVHelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: const CustomAppbarTitleLarge(title: 'Hướng Dẫn Sử Dụng'),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(20.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Container(
              padding: EdgeInsets.all(20.w),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16.r),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.help_center_outlined,
                    color: theme.colorScheme.primary,
                    size: 32.sp,
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: Text(
                      'Chào mừng bạn đến với trang quản lý CV!',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 24.h),

            // Section 1: Tìm kiếm và lọc
            _buildSection(
              theme,
              icon: Icons.search_rounded,
              title: 'Tìm kiếm và Lọc CV',
              items: [
                'Tìm kiếm CV nhanh chóng bằng tên file.',
                'Lọc CV theo định dạng PDF hoặc Word.',
                'Sử dụng menu (⋮) ở góc trên để sắp xếp danh sách CV theo tên hoặc ngày tạo.',
              ],
            ),
            SizedBox(height: 20.h),

            // Section 2: Xem và quản lý CV
            _buildSection(
              theme,
              icon: Icons.folder_rounded,
              title: 'Xem và Quản Lý CV',
              items: [
                'Nhấn vào một CV để xem nội dung chi tiết.',
                'Sử dụng menu (⋮) trên mỗi CV để:',
                '  • Chỉnh sửa tên CV',
                '  • Chia sẻ link CV',
                '  • Tải xuống CV về thiết bị',
                '  • Xóa CV khỏi hệ thống',
              ],
            ),
            SizedBox(height: 20.h),

            // Section 3: Thêm CV mới
            _buildSection(
              theme,
              icon: Icons.add_circle_outline_rounded,
              title: 'Thêm CV Mới',
              items: [
                'Nhấn nút "Thêm CV" ở góc dưới bên phải để:',
                '  • Tải lên CV từ máy (PDF, DOC, DOCX)',
                '  • Tạo CV bằng AI (sắp ra mắt)',
                '  • Sử dụng các mẫu CV chuyên nghiệp có sẵn',
              ],
            ),
            SizedBox(height: 20.h),

            // Section 4: Mẹo và lưu ý
            _buildSection(
              theme,
              icon: Icons.lightbulb_outline_rounded,
              title: 'Mẹo và Lưu Ý',
              items: [
                'Đặt tên CV rõ ràng để dễ tìm kiếm.',
                'Nên có ít nhất một CV mặc định để ứng tuyển nhanh.',
                'Kiểm tra định dạng file trước khi tải lên.',
                'Có thể xem lại hướng dẫn này bất cứ lúc nào từ menu.',
              ],
            ),
            SizedBox(height: 32.h),

            // Close button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.colorScheme.primary,
                  foregroundColor: theme.colorScheme.onPrimary,
                  padding: EdgeInsets.symmetric(vertical: 16.h),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  elevation: 2,
                ),
                child: Text(
                  'TÔI ĐÃ HIỂU',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onPrimary,
                  ),
                ),
              ),
            ),
            SizedBox(height: 20.h),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(
    ThemeData theme, {
    required IconData icon,
    required String title,
    required List<String> items,
  }) {
    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(
          color: theme.dividerColor.withValues(alpha: 0.3),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(8.w),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8.r),
                ),
                child: Icon(
                  icon,
                  color: theme.colorScheme.primary,
                  size: 24.sp,
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 12.h),
          ...items.map((item) => Padding(
                padding: EdgeInsets.only(bottom: 8.h),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: EdgeInsets.only(top: 6.h, right: 8.w),
                      child: Container(
                        width: 6.w,
                        height: 6.w,
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        item,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          height: 1.6,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              )),
        ],
      ),
    );
  }
}

