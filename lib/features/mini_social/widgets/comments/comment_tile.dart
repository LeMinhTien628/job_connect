import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:job_connect/config/utils/image_url.dart';

class CommentTile extends StatelessWidget {
  final String username;
  final String textContent;
  final String time;
  final String icon;
  final int count;
  final String avatarUrl;
  final String? imageUrl;
  final String? commentIcon;
  final VoidCallback onReplyTap;
  final VoidCallback onReactTap;
  final VoidCallback? onUserTap;
  final bool isLiked;
  final int likesCount;
  final VoidCallback? onReportTap;

  const CommentTile({
    super.key,
    required this.username,
    required this.textContent,
    required this.time,
    required this.icon,
    required this.count,
    required this.avatarUrl,
    this.imageUrl,
    this.commentIcon,
    required this.onReplyTap,
    required this.onReactTap,
    this.onUserTap,
    this.isLiked = false,
    this.likesCount = 0,
    this.onReportTap,
  });

  // Helper function để kiểm tra xem string có phải là URL không
  bool _isUrl(String text) {
    if (text.trim().isEmpty) return false;
    try {
      final uri = Uri.parse(text.trim());
      return uri.hasScheme && (uri.scheme == 'http' || uri.scheme == 'https');
    } catch (e) {
      return false;
    }
  }

  // Helper function để parse content và tìm @mentions để in đậm
  // Regex match @tên cho đến khi gặp dấu câu hoặc ký tự đặc biệt (hỗ trợ tiếng Việt)
  List<TextSpan> _parseContentWithMentions(String content, ThemeData theme) {
    if (content.isEmpty) return [];
    
    final List<TextSpan> spans = [];
    // Regex match @tên - match từ @ đến khi gặp dấu câu, ký tự đặc biệt, hoặc kết thúc chuỗi
    // Cho phép khoảng trắng trong tên (ví dụ: @Le minh tien)
    // Pattern: @ theo sau bởi các ký tự (bao gồm khoảng trắng) cho đến khi gặp dấu câu
    // Dừng khi gặp: dấu câu, @, hoặc ký tự đặc biệt (nhưng cho phép khoảng trắng trong tên)
    // Sử dụng pattern đơn giản: match từ @ đến khi gặp dấu câu (cho phép khoảng trắng)
    final RegExp mentionRegex = RegExp(r'@([^@.,!?;:()\[\]{}"''<>]+)');
    int lastIndex = 0;
    
    for (final match in mentionRegex.allMatches(content)) {
      // Thêm text trước @mention
      if (match.start > lastIndex) {
        spans.add(TextSpan(
          text: content.substring(lastIndex, match.start),
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.normal,
            fontSize: 14.sp,
            color: theme.colorScheme.onSurface,
          ),
        ));
      }
      
      // Lấy full mention text (bao gồm @)
      final mentionText = match.group(0) ?? '';
      
      // Thêm @mention in đậm (full tên, bao gồm cả khoảng trắng trong tên)
      // KHÔNG trim để giữ nguyên toàn bộ tên kể cả khoảng trắng
      spans.add(TextSpan(
        text: mentionText,
        style: theme.textTheme.bodyMedium?.copyWith(
          fontWeight: FontWeight.bold,
          fontSize: 14.sp,
          color: Colors.black, // Tô đen (màu đen) như yêu cầu
        ),
      ));
      
      lastIndex = match.end;
    }
    
    // Thêm text còn lại sau @mention cuối cùng
    if (lastIndex < content.length) {
      spans.add(TextSpan(
        text: content.substring(lastIndex),
        style: theme.textTheme.bodyMedium?.copyWith(
          fontWeight: FontWeight.normal,
          fontSize: 14.sp,
          color: theme.colorScheme.onSurface,
        ),
      ));
    }
    
    // Nếu không có @mention nào, trả về text bình thường
    if (spans.isEmpty) {
      spans.add(TextSpan(
        text: content,
        style: theme.textTheme.bodyMedium?.copyWith(
          fontWeight: FontWeight.normal,
          fontSize: 14.sp,
          color: theme.colorScheme.onSurface,
        ),
      ));
    }
    
    return spans;
  }


  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          borderRadius: BorderRadius.circular(16.r),
          onTap: onUserTap,
          child: CircleAvatar(
            radius: 16.r,
            backgroundImage: ImageUtils.getImageProvider(avatarUrl),
          ),
        ),
        SizedBox(width: 8.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(16.r),
                onTap: onUserTap,
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(16.r),
                      border: Border.all(
                        color: theme.dividerColor.withValues(alpha: 0.3),
                        width: 1, // độ dày border
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 4,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      RichText(
                        text: TextSpan(
                          text: "$username  ",
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            fontSize: 14.sp,
                            color: theme.colorScheme.onSurface,
                          ),
                          children: [
                            if (commentIcon != null)
                              TextSpan(
                                text: " $commentIcon ",
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontSize: 18.sp,
                                ),
                              ),
                            // Chỉ hiển thị text nếu không phải URL
                            if (!_isUrl(textContent))
                              ..._parseContentWithMentions(textContent, theme),
                          ],
                        ),
                      ),
                      // Hiển thị ảnh nếu content là URL hoặc có imageUrl
                      if ((_isUrl(textContent) || (imageUrl != null && imageUrl!.isNotEmpty))) ...[
                        SizedBox(height: 8.h),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8.r),
                          child: Image.network(
                            _isUrl(textContent) ? textContent : imageUrl!,
                            width: 200.w,
                            height: 200.w,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) => Container(
                              width: 200.w,
                              height: 200.w,
                              color: Colors.grey[200],
                              child: Icon(Icons.broken_image_rounded, size: 48.sp),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              SizedBox(height: 4.h),
              Row(
                children: [
                  // Like button với icon
                  GestureDetector(
                    onTap: onReactTap,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isLiked ? Icons.local_fire_department_rounded : Icons.local_fire_department_outlined,
                          size: 16.sp,
                          color: isLiked ? Colors.red : theme.colorScheme.onSurfaceVariant,
                        ),
                        if (likesCount > 0) ...[
                          SizedBox(width: 4.w),
                          Text(
                            '$likesCount',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: isLiked ? Colors.red : theme.colorScheme.onSurfaceVariant,
                              fontSize: 11.sp,
                              fontWeight: isLiked ? FontWeight.bold : FontWeight.normal,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  SizedBox(width: 12.w),
                  GestureDetector(
                    onTap: onReplyTap,
                    child: Text(
                      "Trả lời",
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontSize: 11.sp,
                      ),
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Text(
                    time,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontSize: 11.sp,
                    ),
                  ),
                  SizedBox(width: 12.w),
                  // Report button với icon
                  if (onReportTap != null)
                    GestureDetector(
                      onTap: onReportTap,
                      child: Text(
                        'Báo cáo',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontSize: 11.sp,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}