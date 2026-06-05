  import 'package:collection/collection.dart';
  import 'package:flutter/material.dart';
  import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:job_connect/config/enum/friend_status.dart';
  import 'package:provider/provider.dart';
  import 'package:job_connect/config/constant/app_images.dart';
  import 'package:job_connect/config/constant/app_strings.dart';
  import 'package:job_connect/config/utils/dialog_utils.dart';
  import 'package:job_connect/config/utils/snackbar_app.dart';
  import 'package:job_connect/features/mini_social/model/conversation_model.dart';
  import 'package:job_connect/features/mini_social/model/social_connection_model.dart';
  import 'package:job_connect/features/mini_social/model/social_post_model.dart';
  import 'package:job_connect/features/mini_social/service/social_connection_service.dart';
  import 'package:job_connect/features/mini_social/view_model/conversation_view_model.dart';
  import 'package:job_connect/features/mini_social/view_model/social_connection_view_model.dart';
  import 'package:job_connect/features/mini_social/view_model/social_post_view_model.dart';
  import 'package:job_connect/features/profile/view_model/user_view_model.dart';
  import 'package:job_connect/features/profile/model/user_model.dart';
  import 'package:job_connect/features/mini_social/widgets/profile/profile_actions.dart';
  import 'package:job_connect/features/mini_social/widgets/profile/profile_avatar.dart';
  import 'package:job_connect/features/mini_social/widgets/profile/profile_goals.dart';
  import 'package:job_connect/features/mini_social/widgets/profile/profile_header.dart';
  import 'package:job_connect/features/mini_social/widgets/profile/profile_stats.dart';
  import 'package:job_connect/features/mini_social/widgets/profile/profile_post_card.dart';
  import 'package:job_connect/config/widgets/unfocus_widget.dart';
  import 'package:job_connect/features/mini_social/widgets/shimmer/social_profile_shimmer.dart';
  import 'package:job_connect/config/constant/app_colors.dart';

  class SocialProfileScreen extends StatefulWidget {
    final String idUser;
    const SocialProfileScreen({super.key, required this.idUser});

    @override
    State<SocialProfileScreen> createState() => _SocialProfileScreenState();
  }

  class _SocialProfileScreenState extends State<SocialProfileScreen> {
    bool _isLoadingFriendAction = false; // loading cho nút friend
    int _friendsCount = 0; // Số bạn bè của user đang xem

    late UserViewModel userVm;
    late SocialPostViewModel socialPostVm;
    late SocialConnectionViewModel socialConnectionVm;
    late ConversationViewModel conversationVm;
    final SocialConnectionService _connectionService = SocialConnectionService();

    @override
    void initState() {
      super.initState();
      userVm = context.read<UserViewModel>();
      socialPostVm = context.read<SocialPostViewModel>();
      socialConnectionVm = context.read<SocialConnectionViewModel>();
      conversationVm = context.read<ConversationViewModel>();

      WidgetsBinding.instance.addPostFrameCallback((_) async {
        await _onRefresh();
      });
    }

    Future<void> _onRefresh() async {
      await userVm.getViewUser(widget.idUser);
      await socialPostVm.getPostsByUserId(widget.idUser);
      
      final currentUserId = userVm.currentUser?.idUser;
      if (currentUserId == null) return;
      
      // QUAN TRỌNG: Load connections của current user TRƯỚC để kiểm tra trạng thái bạn bè
      // Điều này đảm bảo socialConnectionVm.friends chứa friends của current user
      await socialConnectionVm.loadAllConnections(userId: currentUserId);
      
      // Fetch số bạn bè của user đang xem profile
      // Sử dụng service trực tiếp để KHÔNG ảnh hưởng đến state của ViewModel
      try {
        final friendsList = await _connectionService.getFriends(userId: widget.idUser);
        if (mounted) {
          setState(() {
            _friendsCount = friendsList.length;
          });
        }
      } catch (e) {
        // Nếu lỗi, giữ giá trị cũ hoặc set về 0
        if (mounted) {
          setState(() {
            _friendsCount = 0;
          });
        }
      }
      
      // Đảm bảo connections của current user vẫn được giữ nguyên
      // (không cần load lại vì đã load ở trên và không bị thay đổi)
    }

    /// Tính trạng thái bạn bè dựa vào ViewModel
    FriendStatus getFriendStatus() {
      final currentUserId = userVm.currentUser?.idUser;
      if (currentUserId == null) return FriendStatus.notFriend;

      if (socialConnectionVm.friends.any((f) => f.id == widget.idUser)) {
        return FriendStatus.friend;
      } else if (socialConnectionVm.sentRequests.any((r) => r.idUser2 == widget.idUser)) {
        return FriendStatus.requestSent;
      } else if (socialConnectionVm.requests.any((r) => r.idUser1 == widget.idUser)) {
        return FriendStatus.requestReceived;
      }
      return FriendStatus.notFriend;
    }

    /// Xử lý action bạn bè, update UI ngay lập tức
    Future<void> _handleFriendAction(FriendStatus action) async {
      final currentUser = userVm.currentUser;
      if (currentUser == null) return;

      // Nếu là hành động hủy kết bạn, hiển thị dialog xác nhận
      if (action == FriendStatus.friend) {
        DialogUtils.showConfirmationDialog(
          context: context,
          title: "Hủy kết bạn?",
          message: "Bạn có chắc chắn muốn hủy kết bạn với người này không?",
          icon: Icons.person_remove,
          iconColor: Colors.red,
          confirmButtonColor: Colors.red,
          backgroundColor: Colors.red.withOpacity(0.1),
          onConfirm: () async {
            await _performUnfriend(currentUser);
          },
        );
        return;
      }

      // Các hành động khác thực hiện trực tiếp
      await _performFriendAction(action, currentUser);
    }

    /// Thực hiện hành động hủy kết bạn
    Future<void> _performUnfriend(UserModel currentUser) async {
      setState(() => _isLoadingFriendAction = true);

      try {
        await socialConnectionVm.unfriend(
            userId1: currentUser.idUser, userId2: widget.idUser);
        
        // load lại connections với current user ID để cập nhật UI
        await socialConnectionVm.loadAllConnections(userId: currentUser.idUser);
        if (mounted) {
          setState(() {}); // rebuild UI
          SnackbarApp.show(
            context,
            title: 'Thành công',
            message: 'Đã hủy kết bạn',
            backgroundColor: Colors.green,
          );
        }
      } catch (e) {
        if (mounted) {
          SnackbarApp.show(
            context,
            title: 'Lỗi',
            message: 'Không thể hủy kết bạn: ${e.toString()}',
            backgroundColor: AppColors.error,
          );
        }
      } finally {
        if (mounted) {
          setState(() => _isLoadingFriendAction = false);
        }
      }
    }

    /// Thực hiện các hành động bạn bè khác
    Future<void> _performFriendAction(FriendStatus action, UserModel currentUser) async {
      setState(() => _isLoadingFriendAction = true);

      final request = SocialConnectionRequest(
        fromUserId: currentUser.idUser,
        toUserId: widget.idUser,
      );

      try {
        switch (action) {
          case FriendStatus.requestSent:
            await socialConnectionVm.cancelRequest(request: request);
            break;
          case FriendStatus.requestReceived:
            await socialConnectionVm.acceptRequest(request: request);
            break;
          case FriendStatus.notFriend:
            await socialConnectionVm.sendRequest(request: request);
            break;
          case FriendStatus.friend:
            // Không xử lý ở đây, đã xử lý trong _performUnfriend
            break;
        }
        // load lại connections với current user ID để cập nhật UI
        await socialConnectionVm.loadAllConnections(userId: currentUser.idUser);
        if (mounted) {
          setState(() {}); // rebuild UI
        }
      } catch (e) {
        if (mounted) {
          SnackbarApp.show(
            context,
            title: 'Lỗi',
            message: 'Không thể thực hiện thao tác: ${e.toString()}',
            backgroundColor: AppColors.error,
          );
        }
      } finally {
        if (mounted) {
          setState(() => _isLoadingFriendAction = false);
        }
      }
    }

    /// Xử lý nhắn tin - tạo conversation mới nếu chưa có
    Future<void> _onMessagePressed() async {
      final currentUser = userVm.currentUser;
      if (currentUser == null) return;

      // Tìm conversation đã tồn tại
      ConversationModel? conversation = conversationVm.conversations.firstWhereOrNull(
        (c) =>
            c.members.length == 2 &&
            c.members.contains(currentUser.idUser) &&
            c.members.contains(widget.idUser),
      );

      // Nếu chưa có, tạo conversation mới
      if (conversation == null) {
        conversation = await conversationVm.createConversation(
          memberIds: [currentUser.idUser, widget.idUser],
        );
      if (conversation == null) {
        if (mounted) {
          SnackbarApp.show(
            context,
            title: 'Lỗi',
            message: 'Không thể tạo cuộc trò chuyện',
            backgroundColor: Colors.red,
          );
        }
        return;
      }
      }

      // Lấy thông tin user để navigate
      final otherUser = await userVm.getViewUser(widget.idUser);
      final currentAvatar = currentUser.avatarUrl ?? AppImages.defaultAvatar;

      if (!mounted) return;

      // Navigate đến messenger detail
      context.push(
        '/social/messenger-detail',
        extra: {
          'isLoggedIn': true,
          'idUser': currentUser.idUser,
          'conversationId': conversation.idConversation,
          'otherUserName': otherUser?.userName ?? 'Người dùng',
          'otherUserId': widget.idUser,
          'otherUserAvatar': otherUser?.avatarUrl ?? AppImages.defaultAvatar,
          'currentUserAvatar': currentAvatar,
        },
      );
    }

  // Tính tổng số lượt thích từ các posts của user
  int _calculateTotalLikes(List<SocialPostModel> posts) {
    return posts.fold<int>(0, (sum, post) => sum + post.likesCount);
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserViewModel>().viewedUser;
    final posts = context.watch<SocialPostViewModel>()
        .posts
        .where((p) => p.idUser == widget.idUser)
        .toList();
    final totalLikes = _calculateTotalLikes(posts);
    final totalShared = context.watch<SocialPostViewModel>().totalShared;

    if (userVm.isDetailLoading) return const SocialProfileShimmer();

    final isCurrentUser = userVm.currentUser?.idUser == user?.idUser;

      return Scaffold(
        backgroundColor: Colors.grey[50],
        body: SafeArea(
          child: UnfocusWidget(
            child: RefreshIndicator(
              onRefresh: _onRefresh,
              child: DefaultTabController(
                length: 2,
                child: NestedScrollView(
                  headerSliverBuilder: (_, __) => [
                    SliverToBoxAdapter(
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.blue.shade50,
                              Colors.white,
                            ],
                          ),
                        ),
                        child: Padding(
                          padding: EdgeInsets.all(20.w),
                          child: Column(
                            children: [
                              ProfileHeader(
                                isCurrentUser: isCurrentUser,
                                isFriend: getFriendStatus() == FriendStatus.friend,
                                isLoading: _isLoadingFriendAction,
                                onBack: () => context.pop(),
                              ),
                              SizedBox(height: 20.h),
                              ProfileAMainAvatar(
                                imageUrl: user?.avatarUrl ?? AppImages.logoApp,
                              ),
                              SizedBox(height: 16.h),
                              Text(
                                user?.userName ?? "Người dùng ${AppStrings.appName}",
                                style: TextStyle(
                                  fontSize: 22.sp,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                              if (user?.email != null) ...[
                                SizedBox(height: 4.h),
                                Text(
                                  user!.email,
                                  style: TextStyle(
                                    fontSize: 14.sp,
                                    color: Colors.grey[600],
                                  ),
                                ),
                              ],
                              SizedBox(height: 20.h),
                              Container(
                                padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16.r),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.05),
                                      blurRadius: 10,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: ProfileStats(friends: _friendsCount, likes: totalLikes),
                              ),
                              SizedBox(height: 20.h),
                              if (!isCurrentUser)
                                ProfileActions(
                                  friendStatus: getFriendStatus(),
                                  isLoading: _isLoadingFriendAction,
                                  onMessagePressed: _onMessagePressed,
                                  onAddFriend: () => _handleFriendAction(FriendStatus.notFriend),
                                  onUnfriend: () => _handleFriendAction(FriendStatus.friend),
                                  onAcceptRequest: () => _handleFriendAction(FriendStatus.requestReceived),
                                  onCancelRequest: () => _handleFriendAction(FriendStatus.requestSent),
                                ),
                              SizedBox(height: 20.h),
                              Container(
                                padding: EdgeInsets.all(20.w),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16.r),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.05),
                                      blurRadius: 10,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: ProfileGoals(
                                  posts: posts.length,
                                  likes: totalLikes,
                                  shared: totalShared,
                                  followers: _friendsCount,
                                ),
                              ),
                              SizedBox(height: 8.h),
                            ],
                          ),
                        ),
                      ),
                    ),
                    SliverPersistentHeader(
                      pinned: true,
                      delegate: _SliverAppBarDelegate(
                        const TabBar(
                          labelColor: Colors.black,
                          unselectedLabelColor: Colors.grey,
                          indicatorColor: Colors.blue,
                          tabs: [Tab(text: "Đã đăng"), Tab(text: "Video")],
                        ),
                      ),
                    ),
                  ],
                  body: TabBarView(
                    children: [
                      posts.isEmpty
                          ? Center(
                              child: Text(
                                "Chưa có bài viết",
                                style: TextStyle(fontSize: 16.sp, color: Colors.grey),
                              ),
                            )
                          : ListView.builder(
                              itemCount: posts.length,
                              itemBuilder: (context, index) {
                                final post = posts[index];
                                return ProfilePostCard(
                                  post: post,
                                  isCurrentUser: isCurrentUser,
                                  onTap: () {
                                    context.push(
                                      '/social/detail-post',
                                      extra: {
                                        'socialPostModel': post,
                                        'isLoggedIn': true,
                                        'idUser': userVm.currentUser?.idUser ?? '',
                                      },
                                    );
                                  },
                                  onEdit: () {
                                    context.push(
                                      '/social/edit-post',
                                      extra: {'socialPostModel': post},
                                    );
                                  },
                                  onDelete: () {
                                    DialogUtils.showConfirmationDialog(
                                      context: context,
                                      title: "Xóa bài viết",
                                      message: "Bạn muốn xóa bài viết này?",
                                      icon: Icons.delete_forever_rounded,
                                      onConfirm: () async {
                                        socialPostVm.deletePost(post.idPost);
                                        context.pop();
                                        await _onRefresh();
                                      },
                                    );
                                  },
                                  onViewDetail: () {
                                    context.push(
                                      '/social/detail-post',
                                      extra: {
                                        'socialPostModel': post,
                                        'isLoggedIn': true,
                                        'idUser': userVm.currentUser?.idUser ?? '',
                                      },
                                    );
                                  },
                                );
                              },
                            ),
                      Center(
                        child: Text(
                          "Chưa có video",
                          style: TextStyle(fontSize: 16.sp, color: Colors.grey),
                        ),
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

  class _SliverAppBarDelegate extends SliverPersistentHeaderDelegate {
    final TabBar tabBar;
    const _SliverAppBarDelegate(this.tabBar);

    @override
    double get minExtent => tabBar.preferredSize.height;
    @override
    double get maxExtent => tabBar.preferredSize.height;

    @override
    Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
      return Container(color: Colors.white, child: tabBar);
    }

    @override
    bool shouldRebuild(_SliverAppBarDelegate oldDelegate) => false;
  }
