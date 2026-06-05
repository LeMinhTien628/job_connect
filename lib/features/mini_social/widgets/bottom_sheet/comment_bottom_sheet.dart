import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:job_connect/config/widgets/background_error_state.dart';
import 'package:shimmer/shimmer.dart';
import 'package:job_connect/config/utils/date_utils_helper.dart';
import 'package:job_connect/config/utils/snackbar_app.dart';
import 'package:job_connect/config/constant/app_colors.dart';
import 'package:job_connect/features/mini_social/model/social_comment_model.dart';
import 'package:job_connect/features/mini_social/widgets/comments/comment_input_field.dart';
import 'package:job_connect/features/mini_social/widgets/comments/comment_tile.dart';
import 'package:job_connect/features/mini_social/view_model/comment_toxic_view_model.dart';
import 'package:provider/provider.dart';

class CommentBottomSheet extends StatefulWidget {
  final TextEditingController commentController;
  final Future<void> Function(String text, String? parentId, String? imagePath, String? icon) onSubmit;
  final List<SocialCommentModel> comments;
  final Future<void> Function()? onRefresh;
  final Function(SocialCommentModel)? onReply;
  final Function(SocialCommentModel)? onReact;
  final Function(SocialCommentModel)? onLike;
  final Function(SocialCommentModel)? onReport;
  final String Function(String userId)? resolveUsername;
  final String Function(String userId)? resolveUserAvatar;
  final bool? isDrag;
  final bool? isScrollComment;
  final bool isLoading; 
  final String? errorMessage;
  final VoidCallback? onRefesh;
  final VoidCallback? onCommentSuccess;
  
  const CommentBottomSheet({
    super.key,
    required this.commentController,
    required this.onSubmit,
    required this.comments,
    this.onRefresh,
    this.onReply,
    this.onReact,
    this.onLike,
    this.onReport,
    this.resolveUsername,
    this.resolveUserAvatar,
    this.isDrag = true,
    this.isScrollComment = true,
    this.isLoading = false,
    this.errorMessage,
    this.onRefesh,
    this.onCommentSuccess,
  });

  @override
  State<CommentBottomSheet> createState() => _CommentBottomSheetState();
}

class _CommentBottomSheetState extends State<CommentBottomSheet> {
  SocialCommentModel? _replyingComment;
  bool _hasText = false;
  String? _selectedReaction;
  String? _selectedImagePath;
  int _inputFieldKey = 0;

  @override
  void initState() {
    super.initState();
    widget.commentController.addListener(_onTextChanged);
  }

  void _onTextChanged() {
    final hasContent = widget.commentController.text.trim().isNotEmpty;
    if (hasContent != _hasText) {
      setState(() => _hasText = hasContent);
    }
  }

  @override
  void dispose() {
    widget.commentController.removeListener(_onTextChanged);
    super.dispose();
  }

  void _onGoToProfile(String idUser) {
    context.push(
      '/social/profile', 
      extra: {
        'idUser': idUser
      }
    );
  }


  void _onReply(SocialCommentModel comment) {
    final username = widget.resolveUsername?.call(comment.idUser) ?? "Người dùng";
    
    widget.commentController.text = "@$username ";
    widget.commentController.selection = TextSelection.fromPosition(
      TextPosition(offset: widget.commentController.text.length),
    );

    setState(() {
      _replyingComment = comment;
      _hasText = true;
    });

    widget.onReply?.call(comment);
  }

  void _cancelReply() {
    setState(() => _replyingComment = null);
    widget.commentController.clear();
  }

  // TODO: Kiểm tra comment độc hại TRƯỚC KHI gửi lên API
  // Future<void> _onSend() async {
  //   final text = widget.commentController.text.trim();
  //   final hasContent = text.isNotEmpty || _selectedImagePath != null;
  //   if (!hasContent) return;
    
  //   // Kiểm tra comment độc hại TRƯỚC KHI gửi lên API
  //   if (text.isNotEmpty) {
  //     final toxicVm = context.read<CommentToxicViewModel>();
      
  //     // Hiển thị loading khi đang kiểm tra
  //     if (mounted) {
  //       SnackbarApp.show(
  //         context,
  //         title: 'Đang kiểm tra...',
  //         message: 'Vui lòng đợi trong giây lát',
  //         backgroundColor: Colors.blue,
  //       );
  //     }
      
  //     final prediction = await toxicVm.predictToxic(text);
      
  //     if (prediction != null && prediction.isToxic) {
  //       // CHẶN HOÀN TOÀN - Không cho gửi comment độc hại hoặc tiêu cực
  //       if (mounted) {
  //         // Xác định loại comment và màu sắc tương ứng
  //         final isNegative = prediction.isNegative;
          
  //         // Màu sắc và text dựa trên loại
  //         final Color primaryColor = isNegative ? Colors.orange : Colors.red;
  //         final Color backgroundColor = isNegative 
  //             ? Colors.orange.shade50 
  //             : Colors.red.shade50;
  //         final Color borderColor = isNegative 
  //             ? Colors.orange.shade200 
  //             : Colors.red.shade200;
  //         final Color iconTextColor = isNegative 
  //             ? Colors.orange.shade700 
  //             : Colors.red.shade700;
          
  //         final String titleText = isNegative ? "Bình luận tiêu cực" : "Bình luận độc hại";
  //         final String contentText = isNegative 
  //             ? "Bình luận của bạn chứa nội dung tiêu cực và không thể được gửi."
  //             : "Bình luận của bạn chứa nội dung độc hại và không thể được gửi.";
  //         final String snackbarTitle = isNegative ? 'Bình luận tiêu cực' : 'Bình luận độc hại';
  //         final String snackbarMessage = isNegative 
  //             ? 'Không thể gửi bình luận chứa nội dung tiêu cực'
  //             : 'Không thể gửi bình luận chứa nội dung độc hại';
          
  //         // Hiển thị dialog cảnh báo
  //         await showDialog<void>(
  //           context: context,
  //           barrierDismissible: false,
  //           builder: (context) => AlertDialog(
  //             title: Row(
  //               children: [
  //                 Icon(Icons.warning_amber_rounded, color: primaryColor, size: 28.sp),
  //                 SizedBox(width: 12.w),
  //                 Expanded(
  //                   child: Text(
  //                     titleText,
  //                     style: TextStyle(
  //                       fontSize: 18.sp,
  //                       fontWeight: FontWeight.bold,
  //                       color: primaryColor,
  //                     ),
  //                   ),
  //                 ),
  //               ],
  //             ),
  //             content: Column(
  //               mainAxisSize: MainAxisSize.min,
  //               crossAxisAlignment: CrossAxisAlignment.start,
  //               children: [
  //                 Text(
  //                   contentText,
  //                   style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w600),
  //                 ),
  //                 SizedBox(height: 12.h),
  //                 Container(
  //                   padding: EdgeInsets.all(12.w),
  //                   decoration: BoxDecoration(
  //                     color: backgroundColor,
  //                     borderRadius: BorderRadius.circular(8.r),
  //                     border: Border.all(color: borderColor),
  //                   ),
  //                   child: Row(
  //                     children: [
  //                       Icon(Icons.info_outline, color: iconTextColor, size: 20.sp),
  //                       SizedBox(width: 8.w),
  //                       Expanded(
  //                         child: Text(
  //                           "Độ tin cậy: ${(prediction.confidence * 100).toStringAsFixed(1)}%",
  //                           style: TextStyle(
  //                             fontSize: 13.sp,
  //                             color: iconTextColor,
  //                             fontWeight: FontWeight.w500,
  //                           ),
  //                         ),
  //                       ),
  //                     ],
  //                   ),
  //                 ),
  //                 SizedBox(height: 12.h),
  //                 Text(
  //                   "Vui lòng chỉnh sửa nội dung bình luận trước khi gửi.",
  //                   style: TextStyle(fontSize: 13.sp, color: Colors.grey.shade700),
  //                 ),
  //               ],
  //             ),
  //             actions: [
  //               TextButton(
  //                 onPressed: () => Navigator.of(context).pop(),
  //                 child: Text(
  //                   "Đã hiểu",
  //                   style: TextStyle(
  //                     color: primaryColor,
  //                     fontWeight: FontWeight.w600,
  //                     fontSize: 14.sp,
  //                   ),
  //                 ),
  //               ),
  //             ],
  //           ),
  //         );
          
  //         // Hiển thị snackbar cảnh báo
  //         SnackbarApp.show(
  //           context,
  //           title: snackbarTitle,
  //           message: snackbarMessage,
  //           backgroundColor: isNegative ? Colors.orange : AppColors.error,
  //         );
  //       }
        
  //       // DỪNG LẠI - Không gọi widget.onSubmit
  //       return;
  //     }
  //   }
    
  //   // Nếu không phát hiện độc hại, tiếp tục gửi comment
  //   final parentId = _replyingComment?.idComment;
  //   try {
  //     await widget.onSubmit(text, parentId, _selectedImagePath, null);
  //     // Clear input sau khi comment thành công
  //     _clearInput();
  //     widget.onCommentSuccess?.call();
  //   } catch (e) {
  //     // Nếu lỗi, không clear input để người dùng có thể thử lại
  //   }
  // }

  // TODO: Gửi comment lên API 
  Future<void> _onSend() async {
    final text = widget.commentController.text.trim();
    final hasContent = text.isNotEmpty || _selectedImagePath != null;

    if (!hasContent) return;

    final parentId = _replyingComment?.idComment;

    try {
      await widget.onSubmit(
        text,
        parentId,
        _selectedImagePath,
        null,
      );

      // Clear input sau khi gửi thành công
      _clearInput();
      widget.onCommentSuccess?.call();
    } catch (e) {
      // Không clear input để người dùng có thể thử lại
      SnackbarApp.show(
        context,
        title: 'Lỗi',
        message: 'Không thể gửi bình luận, vui lòng thử lại',
        backgroundColor: AppColors.error,
      );
    }
  }
  
  // Method để clear input
  void _clearInput() {
    widget.commentController.clear();
    // Gọi callback để clear ảnh trong CommentInputField
    _onImageSelected(null);
    setState(() {
      _hasText = false;
      _replyingComment = null;
      _selectedImagePath = null;
      // Force rebuild CommentInputField bằng cách thay đổi key
      _inputFieldKey++;
    });
  }
  
  void _onImageSelected(String? imagePath) {
    setState(() {
      _selectedImagePath = imagePath;
    });
  }
  

  Map<String?, List<SocialCommentModel>> _groupComments(List<SocialCommentModel> comments) {
    final map = <String?, List<SocialCommentModel>>{};
    for (final c in comments) {
      final parent = c.parentComment;
      map.putIfAbsent(parent, () => []).add(c);
    }
    return map;
  }

 Widget _buildCommentWithReplies(
    SocialCommentModel comment,
    Map<String?, List<SocialCommentModel>> grouped,
  ) {
    final username = widget.resolveUsername?.call(comment.idUser) ?? "Người dùng";
    final avatarUrl = widget.resolveUserAvatar?.call(comment.idUser) ?? "";
    final replies = _collectAllReplies(comment.idComment, grouped);
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 6.h, horizontal: 12.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CommentTile(
            username: username,
            avatarUrl: avatarUrl,
            textContent: comment.content,
            time: DateUtilsHelper.timeAgo(comment.createdAt),
            icon: _selectedReaction ?? '👍',
            count: 0,
            imageUrl: comment.imageUrl,
            commentIcon: comment.icon,
            onReplyTap: () => _onReply(comment),
            onReactTap: () => widget.onLike?.call(comment),
            onUserTap: () => _onGoToProfile(comment.idUser),
            isLiked: comment.isLiked,
            likesCount: comment.likesCount,
            onReportTap: () => widget.onReport?.call(comment),
          ),

          if (replies.isNotEmpty)
            Padding(
              padding: EdgeInsets.only(left: 40.w, top: 4.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: replies.map((reply) {
                  final replyUsername = widget.resolveUsername?.call(reply.idUser) ?? "Người dùng";
                  final replyAvatar = widget.resolveUserAvatar?.call(reply.idUser) ?? "";

                  return Padding(
                    padding: EdgeInsets.only(bottom: 6.h),
                    child: CommentTile(
                      username: replyUsername,
                      avatarUrl: replyAvatar,
                      textContent: reply.content,
                      time: DateUtilsHelper.timeAgo(reply.createdAt),
                      icon: _selectedReaction ?? '👍',
                      count: 0,
                      imageUrl: reply.imageUrl,
                      commentIcon: reply.icon,
                      onReplyTap: () => _onReply(comment), 
                      onReactTap: () => widget.onLike?.call(reply),
                      onUserTap: () => _onGoToProfile(reply.idUser),
                      isLiked: reply.isLiked,
                      likesCount: reply.likesCount,
                      onReportTap: () => widget.onReport?.call(reply),
                    ),
                  );
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }

  List<SocialCommentModel> _collectAllReplies(
    String? parentId,
    Map<String?, List<SocialCommentModel>> grouped,
  ) {
    final result = <SocialCommentModel>[];
    final directReplies = grouped[parentId] ?? [];

    for (final reply in directReplies) {
      result.add(reply);
      result.addAll(_collectAllReplies(reply.idComment, grouped)); 
    }
    return result;
  }

  // Widget shimmer cho loading
  Widget _buildShimmer() {
    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      itemCount: 5,
      itemBuilder: (_, __) => Shimmer.fromColors(
        baseColor: Colors.grey[300]!,
        highlightColor: Colors.grey[100]!,
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 6.h, horizontal: 12.w),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(width: 40.w, height: 40.w, decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle)),
              SizedBox(width: 8.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(height: 12.h, color: Colors.white, margin: EdgeInsets.only(bottom: 4.h)),
                    Container(height: 10.h, width: double.infinity, color: Colors.white, margin: EdgeInsets.only(bottom: 4.h)),
                    Container(height: 10.h, width: 150.w, color: Colors.white),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final grouped = _groupComments(widget.comments);
    final rootComments = grouped[null] ?? [];

    final keyboardHeight = MediaQuery.of(context).viewInsets.bottom;
    
    return Column(
      mainAxisSize: MainAxisSize.max,
      children: [
        // Phần comment list - có thể scroll
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(height: 8.h),
              if (widget.isDrag == true)
                Container(
                  height: 4.h,
                  width: 40.w,
                  decoration: BoxDecoration(
                    color: Colors.grey[400],
                    borderRadius: BorderRadius.circular(2.r),
                  ),
                ),
              
              // Comment list hoặc shimmer khi loading
              Expanded(
                child: widget.isLoading
                    ? _buildShimmer()
                    :  widget.errorMessage != null
                      ? BackgroundErrorState(
                          title: "Hệ thống đang gặp sự cố\nVui lòng thử lại sau.\n ${widget.errorMessage}",
                          onRetry: () => widget.onRefesh,
                        )
                      : RefreshIndicator(
                          onRefresh: widget.onRefresh ?? () async {},
                          child: rootComments.isEmpty
                            ? Center(
                                child: Padding(
                                  padding: EdgeInsets.symmetric(vertical: 16.h),
                                  child: Text(
                                    "Chưa có bình luận nào",
                                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                      color: Theme.of(context).colorScheme.tertiary.withValues(alpha: 0.6),
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              )
                            : ListView.builder(
                                shrinkWrap: widget.isScrollComment == false,
                                physics: widget.isScrollComment == true
                                    ? const BouncingScrollPhysics()
                                    : const NeverScrollableScrollPhysics(),
                                itemCount: rootComments.length,
                                itemBuilder: (_, i) => _buildCommentWithReplies(rootComments[i], grouped),
                              ),
                        ),
              ),
            ],
          ),
        ),

        // Phần input field - cố định ở dưới cùng
        SafeArea(
          top: false,
          child: Container(
            color: Colors.white,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Divider(height: 1.h),
                
                // Replying bar
                if (_replyingComment != null)
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 4.h),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            "Đang trả lời ${widget.resolveUsername?.call(_replyingComment!.idUser) ?? "người dùng"}",
                            style: TextStyle(fontSize: 14.sp, color: Colors.grey),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        GestureDetector(
                          onTap: _cancelReply,
                          child: Text(
                            "Huỷ",
                            style: TextStyle(fontSize: 14.sp, color: Colors.blue),
                          ),
                        ),
                      ],
                    ),
                  ),

                // Input field - cố định
                Padding(
                  padding: EdgeInsets.only(
                    left: 8.w,
                    right: 8.w,
                    top: 8.w,
                    bottom: 8.w,
                  ),
                  child: Padding(
                    padding: EdgeInsets.only(bottom: keyboardHeight),
                    child: CommentInputField(
                      key: ValueKey(_inputFieldKey),
                      controller: widget.commentController,
                      hasText: _hasText || _selectedImagePath != null,
                      onChanged: (value) => setState(() => _hasText = value.trim().isNotEmpty),
                      onSend: (_hasText || _selectedImagePath != null) ? _onSend : null,
                      onImageSelected: _onImageSelected,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}