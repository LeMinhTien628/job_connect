import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:job_connect/config/constant/app_images.dart';
import 'package:job_connect/config/enum/messenger_type.dart';
import 'package:job_connect/config/utils/date_utils_helper.dart';
import 'package:job_connect/config/utils/dialog_utils.dart';
import 'package:job_connect/config/utils/file_utils.dart';
import 'package:job_connect/config/utils/image_url.dart';
import 'package:job_connect/features/mini_social/model/message_model.dart';
import 'package:job_connect/features/mini_social/model/social_groups_model.dart';
import 'package:job_connect/features/mini_social/model/social_post_model.dart';
import 'package:job_connect/features/mini_social/view_model/social_groups_view_model.dart';
import 'package:job_connect/features/mini_social/view_model/social_post_view_model.dart';
import 'package:provider/provider.dart';
import 'package:collection/collection.dart';

class ChatMessageItem extends StatefulWidget {
  final MessageModel msg;
  final bool isMe;
  final bool showDetails;
  final String avatarUrl;
  final String idUser;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final VoidCallback onOpenProfile;

  const ChatMessageItem({
    super.key,
    required this.msg,
    required this.isMe,
    required this.showDetails,
    required this.avatarUrl,
    required this.idUser,
    required this.onTap,
    required this.onOpenProfile,
    required this.onLongPress,
  });

  @override
  State<ChatMessageItem> createState() => _ChatMessageItemState();
}

class _ChatMessageItemState extends State<ChatMessageItem> {
  SocialPostModel? _fetchedPost;
  bool _isLoadingPost = false;

  bool _isPostId(String content) {
    // Kiểm tra xem content có phải là postId (32 ký tự hex) không
    return RegExp(r'^[a-f0-9]{32}$').hasMatch(content);
  }

  Future<void> _fetchPostIfNeeded(String postId) async {
    if (_fetchedPost != null || _isLoadingPost) return;
    
    final postVm = context.read<SocialPostViewModel>();
    
    // Kiểm tra xem post đã có trong ViewModel chưa
    final existingPost = postVm.posts.firstWhereOrNull((p) => p.idPost == postId) ??
                        postVm.postsOfGroup.firstWhereOrNull((p) => p.idPost == postId);
    
    if (existingPost != null) {
      setState(() => _fetchedPost = existingPost);
      return;
    }
    
    // Nếu chưa có, fetch từ API
    setState(() => _isLoadingPost = true);
    try {
      final fetchedPost = await postVm.refreshPost(postId);
      if (fetchedPost != null && mounted) {
        setState(() {
          _fetchedPost = fetchedPost;
          _isLoadingPost = false;
        });
      } else if (mounted) {
        setState(() => _isLoadingPost = false);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingPost = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final postVm = context.watch<SocialPostViewModel>();
    final groupVm = context.watch<SocialGroupsViewModel>();
    SocialPostModel? post;
    SocialGroupsModel? group;
    
    if (widget.msg.messageType == MessengerType.text.name) {
      group = groupVm.allGroups.firstWhereOrNull((g) => g.idGroup == widget.msg.content);
      
      // Tìm post trong cả posts và postsOfGroup
      post = postVm.posts.firstWhereOrNull((p) => p.idPost == widget.msg.content) ??
             postVm.postsOfGroup.firstWhereOrNull((p) => p.idPost == widget.msg.content);
      
      // Nếu không tìm thấy và content là postId, sử dụng post đã fetch
      if (post == null && _isPostId(widget.msg.content)) {
        post = _fetchedPost;
        
        // Nếu chưa fetch, bắt đầu fetch
        if (post == null && !_isLoadingPost) {
          _fetchPostIfNeeded(widget.msg.content);
        }
      }
    }

    Widget messageContent() {
      // Nếu đang loading post, hiển thị loading indicator
      if (_isLoadingPost && _isPostId(widget.msg.content)) {
        return Container(
          padding: EdgeInsets.all(12.w),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16.r),
            boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4.r)],
          ),
          child: Center(
            child: Padding(
              padding: EdgeInsets.all(16.w),
              child: CircularProgressIndicator(),
            ),
          ),
        );
      }
      
      // Kiểm tra nếu tin nhắn đã bị thu hồi
      if (widget.msg.isRecalled || widget.msg.content == 'Đã thu hồi tin nhắn') {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.undo,
              size: 14.sp,
              color: Colors.grey[600],
            ),
            SizedBox(width: 4.w),
            Text(
              'Đã thu hồi tin nhắn',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 14.sp,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        );
      }
      
      if (post != null) return _buildPostCard(context, post);
      if (group != null) return _buildGroupCard(context, group);
      switch (widget.msg.messageType) {
        case 'text':
        // Kiểm tra xem có HTML không
        final isHtml = widget.msg.content.contains(RegExp(r"<[^>]+>"));
        if (isHtml) {
          return Html(
            data: widget.msg.content,
            style: {
              "body": Style(
                fontSize: FontSize(14.sp),
                color: widget.isMe ? Colors.white : Colors.black87,
              ),
            },
          );
        } else {
          return Text(
            widget.msg.content,
            style: TextStyle(
              color: widget.isMe ? Colors.white : Colors.black87,
              fontSize: 14.sp,
            ),
          );
        }
        case 'image':
          return GestureDetector(
            onLongPress: () => DialogUtils.showImageViewer(
              context,
              [widget.msg.fileUrl ?? AppImages.notImage],
              0,
              canDelete: false,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16.r),
              child: Image.network(
                widget.msg.fileUrl ?? AppImages.notImage,
                width: 200.w,
                fit: BoxFit.cover,
              ),
            ),
          );
        case 'file':
          return _buildFileWidget(context);
        default:
          return Text(widget.msg.content, style: TextStyle(color: widget.isMe ? Colors.white : Colors.black87));
      }
    }

    return GestureDetector(
      onTap: widget.onTap,
      onLongPress: widget.onLongPress,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 4.h),
        child: Column(
          crossAxisAlignment: widget.isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            if (widget.showDetails)
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 12.h),
                child: Align(
                  alignment: Alignment.center,
                  child: Text(
                    DateUtilsHelper.formatDateTime(widget.msg.sentAt),
                    style: TextStyle(fontSize: 12.sp, color: Colors.grey),
                  ),
                ),
              ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: widget.isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
              children: [
                if (!widget.isMe)
                  GestureDetector(
                    onTap: widget.onOpenProfile,
                    child: CircleAvatar(radius: 18.r, backgroundImage: ImageUtils.getImageProvider(widget.avatarUrl)),
                  ),
                if (!widget.isMe) SizedBox(width: 8.w),
                Flexible(
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
                    decoration: BoxDecoration(
                      color: widget.msg.messageType == 'text' && post == null && group == null && !widget.msg.isRecalled
                          ? (widget.isMe ? Colors.lightBlue : Colors.grey[200])
                          : (widget.msg.isRecalled 
                              ? Colors.grey[100] 
                              : Colors.transparent),
                      borderRadius: BorderRadius.circular(20.r),
                    ),
                    child: messageContent(),
                  ),
                ),
              ],
            ),
            if (widget.showDetails)
              Padding(
                padding: EdgeInsets.only(top: 8.h, left: widget.isMe ? 0 : 46.w, right: widget.isMe ? 46.w : 0),
                child: Text(
                  widget.isMe
                      ? (widget.msg.isRead
                          ? "Đã xem • ${DateUtilsHelper.timeAgo(widget.msg.sentAt)} trước"
                          : "Đã gửi • ${DateUtilsHelper.timeAgo(widget.msg.sentAt)} trước")
                      : "Đã xem • ${DateUtilsHelper.timeAgo(widget.msg.sentAt)} trước",
                  style: TextStyle(fontSize: 12.sp, color: Colors.grey),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildFileWidget(BuildContext context) {
    final fileName = widget.msg.fileName ?? "";
    final fileUrl = widget.msg.fileUrl ?? "";
    final icon = getFileIcon(fileName);
    final bgColor = getFileBgColor(fileName, context);
    final iconColor = getFileIconColor(fileName, context);

    return Container(
      padding: EdgeInsets.all(12.w),
      constraints: BoxConstraints(maxWidth: 240.w, minWidth: 160.w),
      decoration: BoxDecoration(
        color: Colors.grey.withValues( alpha: 0.2),
        borderRadius: BorderRadius.circular(16.r),
      ),
      child: InkWell(
        onTap: () => context.push('/resume/file', extra: {'fileUrl': fileUrl, 'fileName': fileName}),
        borderRadius: BorderRadius.circular(16.r),
        child: Row(
          children: [
            Container(
              width: 40.w,
              height: 40.w,
              decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(10.r)),
              child: Icon(icon, size: 22.sp, color: iconColor),
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    fileName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w600, color: Colors.black87),
                  ),
                  SizedBox(height: 4.h),
                  Row(
                    children: [
                      Icon(Icons.sd_storage_outlined, size: 12.sp, color: Colors.grey.shade600),
                      SizedBox(width: 4.w),
                      Text(
                        widget.msg.fileSize != null ? "${widget.msg.fileSize} KB" : "Không rõ dung lượng",
                        style: TextStyle(fontSize: 12.sp, color: Colors.grey.shade700),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPostCard(BuildContext context, SocialPostModel post) {
    return GestureDetector(
      onTap: () async {
        final postVm = context.read<SocialPostViewModel>();
        SocialPostModel postToNavigate = post;
        
        // Luôn fetch post từ API để đảm bảo có đầy đủ thông tin mới nhất
        try {
          final refreshedPost = await postVm.refreshPost(post.idPost);
          if (refreshedPost != null) {
            postToNavigate = refreshedPost;
          }
        } catch (e) {
          // Nếu lỗi, vẫn navigate với post hiện tại
          print('Error fetching post: $e');
        }
        
        if (!context.mounted) return;
        
        context.push(
          '/social/detail-post',
          extra: {
            'socialPostModel': postToNavigate,
            'isLoggedIn': true, 
            'idUser': widget.idUser,
          },
        );
      },
      child: Container(
        padding: EdgeInsets.all(12.w),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16.r),
          boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4.r)],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(radius: 16.r, backgroundImage: ImageUtils.getImageProvider(post.avatarUrl)),
                SizedBox(width: 8.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(post.userName ?? 'Người dùng',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14.sp)),
                      SizedBox(height: 2.h),
                      Text(DateUtilsHelper.timeAgo(post.createdAt),
                          style: TextStyle(fontSize: 12.sp, color: Colors.grey)),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: 8.h),
            if (post.content.isNotEmpty)
              Padding(
                padding: EdgeInsets.only(top: 4.h),
                child: Html(
                  data: post.content,
                  style: {"body": Style(fontSize: FontSize(14.sp), color: Colors.black87)},
                ),
              ),
            if (post.imageUrl != null)
              Padding(
                padding: EdgeInsets.only(top: 8.h),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12.r),
                  child: Image.network(post.imageUrl!, width: double.infinity, height: 120.h, fit: BoxFit.cover),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildGroupCard(BuildContext context, SocialGroupsModel group) {
    final theme = Theme.of(context);

    return GestureDetector(
      onTap: () {
        context.push(
          '/social/group',
          extra: {
            'idGroup': group.idGroup,
            'idUser': widget.idUser,
            'isLoggedIn': true,
          },
        );
      },
      child: Container(
        padding: EdgeInsets.all(12.w),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16.r),
          boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4.r)],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Ảnh nhóm
            ClipRRect(
              borderRadius: BorderRadius.circular(12.r),
              child: Image(
                image: ImageUtils.getImageProvider(group.avatarUrl),
                width: double.infinity,
                height: 120.h,
                fit: BoxFit.cover,
              ),
            ),
            SizedBox(height: 8.h),

            // Tên nhóm
            Text(
              group.groupName,
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, fontSize: 16.sp),
              overflow: TextOverflow.ellipsis,
            ),
            SizedBox(height: 4.h),

            // Privacy + creator
            Row(
              children: [
                Icon(
                  group.privacy.toLowerCase() == 'public' ? Icons.public : Icons.lock,
                  size: 16.sp,
                  color: Colors.grey[600],
                ),
                SizedBox(width: 4.w),
                Text(
                  group.privacy.toLowerCase() == 'public' ? 'Công khai' : 'Riêng tư',
                  style: TextStyle(fontSize: 12.sp, color: Colors.grey[600]),
                ),
                SizedBox(width: 12.w),
                Text(
                  'Người tạo: ${group.creatorName}',
                  style: TextStyle(fontSize: 12.sp, color: Colors.grey[600]),
                ),
              ],
            ),
            SizedBox(height: 4.h),

            // Member count + post count
            Row(
              children: [
                Icon(Icons.group, size: 16.sp, color: Colors.grey[600]),
                SizedBox(width: 4.w),
                Text(
                  '${group.memberCount} thành viên',
                  style: TextStyle(fontSize: 12.sp, color: Colors.grey[600]),
                ),
                SizedBox(width: 12.w),
                Icon(Icons.post_add, size: 16.sp, color: Colors.grey[600]),
                SizedBox(width: 4.w),
                Text(
                  '${group.postCount} bài viết',
                  style: TextStyle(fontSize: 12.sp, color: Colors.grey[600]),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

}
