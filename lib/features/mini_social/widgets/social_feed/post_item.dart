import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:video_player/video_player.dart';
import 'package:job_connect/config/utils/dialog_utils.dart';
import 'package:job_connect/features/mini_social/model/social_post_model.dart';
import 'package:job_connect/features/mini_social/widgets/social_feed/post_action_bar.dart';
import 'package:job_connect/features/mini_social/widgets/social_feed/post_image_grid.dart';
import 'package:job_connect/features/mini_social/widgets/social_feed/post_item_header.dart';
import 'package:job_connect/features/mini_social/widgets/social_feed/fullscreen_video_player.dart';

class PostItem extends StatelessWidget {
  final SocialPostModel socialPostModel;
  final bool isLiked;
  final bool isSaved;
  final bool isAccessJob;
  final String roleName;
  final String idUser;
  final VoidCallback? onFollow;
  final VoidCallback onLike;
  final VoidCallback onSave;
  final VoidCallback onShare;
  final VoidCallback onHide;
  final VoidCallback onCopyLink;
  final VoidCallback onReport;
  final VoidCallback onDeletePost;
  final VoidCallback onEditPost;
  final VoidCallback onOpenDetail;
  final VoidCallback onOpenProfile;
  final VoidCallback onComment;
  final VoidCallback onAccessJob;
  final VoidCallback onGoToGroup;
  final String? groupOwnerId; // ID của Quản trị viên (nếu post thuộc về một nhóm)

  const PostItem({
    super.key,
    required this.socialPostModel,
    required this.isLiked,
    required this.isSaved,
    required this.isAccessJob,
    required this.roleName,
    required this.idUser,
    this.onFollow,
    required this.onLike,
    required this.onSave,
    required this.onShare,
    required this.onHide,
    required this.onCopyLink,
    required this.onReport,
    required this.onDeletePost,
    required this.onEditPost,
    required this.onOpenDetail,
    required this.onOpenProfile,
    required this.onComment,
    required this.onAccessJob,
    required this.onGoToGroup,
    this.groupOwnerId, // Thêm tham số mới
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 12.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: 8.h),

          // Header: Avatar + Info + Theo dõi / Nhận việc
          PostItemHeader(
            socialPostModel: socialPostModel,
            roleName: roleName,
            idUser: idUser,
            onFollow: onFollow ?? () {},
            onHide: onHide,
            onCopyLink: onCopyLink,
            onReport: onReport,
            onDeletePost: onDeletePost,
            onEditPost: onEditPost,
            onOpenProfile: onOpenProfile,
            onGoToGroup: onGoToGroup,
            onOpenDetail: onOpenDetail 
          ),

          // Nội dung bài viết
          if(socialPostModel.content.isNotEmpty)...[
            SizedBox(height: 16.h),
            InkWell(
              splashColor: Colors.transparent,
              highlightColor: Colors.transparent,
              onTap: onOpenDetail,
              child: Html(
                data: socialPostModel.content,
                style: {
                  "body": Style(
                    fontSize: FontSize(14),
                    lineHeight: LineHeight.number(1.5),
                    margin: Margins.zero,
                    padding: HtmlPaddings.zero,
                    color: Colors.black87,
                  ),
                },
              ),
            ),
          ],
          // Nếu không có nội dung text, thêm vùng tap vào khoảng trống để xem chi tiết
          if (socialPostModel.content.isEmpty && 
              ((socialPostModel.imageUrls != null && socialPostModel.imageUrls!.isNotEmpty) ||
               (socialPostModel.videoUrl != null && socialPostModel.videoUrl!.isNotEmpty)))
            ...[
              SizedBox(height: 16.h),
              GestureDetector(
                onTap: onOpenDetail,
                behavior: HitTestBehavior.translucent,
                child: Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(vertical: 8.h),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, size: 16.sp, color: Colors.grey[600]),
                      SizedBox(width: 4.w),
                      Text(
                        'Nhấn để xem chi tiết',
                        style: TextStyle(
                          fontSize: 12.sp,
                          color: Colors.grey[600],
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          if (socialPostModel.imageUrls != null && socialPostModel.imageUrls!.isNotEmpty)...[
            SizedBox(height: socialPostModel.content.isEmpty ? 8.h : 16.h),
            GestureDetector(
              onTap: () => DialogUtils.showImageViewer(context, socialPostModel.imageUrls!, 0),
              child: PostImageGrid(
                imagePaths: socialPostModel.imageUrls!,
              ),
            ),
          ],

          // Hiển thị video nếu có
          if (socialPostModel.videoUrl != null && socialPostModel.videoUrl!.isNotEmpty)...[
            SizedBox(height: 16.h),
            _VideoPlayerWidget(
              videoUrl: socialPostModel.videoUrl!,
            ),
          ],

          SizedBox(height: 8.h),

          // Action Bar: like, save, share, comment, reactions
          PostActionBar(
            likesCount: socialPostModel.likesCount,
            commentCount: socialPostModel.commentsCount,
            sharesCount: socialPostModel.sharesCount,
            isLiked: isLiked,
            isSaved: isSaved,
            isAccessJob: isAccessJob,
            onLike: onLike,
            onSave: onSave,
            onShare: onShare,
            onComment: onComment,
            onAccessJob: onAccessJob,
          ),
        ],
      ),
    );
  }
}

/// Widget để phát video
class _VideoPlayerWidget extends StatefulWidget {
  final String videoUrl;

  const _VideoPlayerWidget({required this.videoUrl});

  @override
  State<_VideoPlayerWidget> createState() => _VideoPlayerWidgetState();
}

class _VideoPlayerWidgetState extends State<_VideoPlayerWidget> {
  VideoPlayerController? _controller;
  bool _isInitialized = false;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _initializeVideo();
  }

  Future<void> _initializeVideo() async {
    try {
      _controller = VideoPlayerController.networkUrl(Uri.parse(widget.videoUrl));
      await _controller!.initialize();
      if (mounted) {
        setState(() {
          _isInitialized = true;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _hasError = true;
        });
      }
    }
  }

  @override
  void dispose() {
    // Không dispose controller ở đây vì có thể được dùng lại trong fullscreen
    // Chỉ dispose nếu không được dùng lại
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_hasError) {
      return Container(
        height: 200.h,
        decoration: BoxDecoration(
          color: Colors.grey[800],
          borderRadius: BorderRadius.circular(12.r),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline, size: 48.sp, color: Colors.white),
              SizedBox(height: 8.h),
              Text(
                'Không thể tải video',
                style: TextStyle(color: Colors.white, fontSize: 14.sp),
              ),
            ],
          ),
        ),
      );
    }

    if (!_isInitialized) {
      return Container(
        height: 200.h,
        decoration: BoxDecoration(
          color: Colors.grey[800],
          borderRadius: BorderRadius.circular(12.r),
        ),
        child: Center(
          child: CircularProgressIndicator(color: Colors.white),
        ),
      );
    }

    return GestureDetector(
      onTap: () {
        // Mở fullscreen video player
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => FullscreenVideoPlayer(
              videoUrl: widget.videoUrl,
              initialController: _controller,
            ),
          ),
        ).then((_) {
          // Khi quay lại từ fullscreen, không dispose controller
          // Controller sẽ được dispose tự động khi widget dispose
        });
      },
      child: Container(
        height: 200.h,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12.r),
          color: Colors.black,
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12.r),
              child: AspectRatio(
                aspectRatio: _controller!.value.aspectRatio,
                child: VideoPlayer(_controller!),
              ),
            ),
            // Play overlay với icon fullscreen
            Container(
              color: Colors.black.withValues(alpha: 0.2),
              child: Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.play_circle_filled,
                      size: 48.sp,
                      color: Colors.white.withValues(alpha: 0.9),
                    ),
                    SizedBox(width: 8.w),
                    Icon(
                      Icons.fullscreen,
                      size: 24.sp,
                      color: Colors.white.withValues(alpha: 0.7),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}