import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:job_connect/config/constant/app_colors.dart';
import 'package:job_connect/config/constant/app_images.dart';
import 'package:job_connect/config/utils/image_url.dart';
import 'package:job_connect/config/utils/snackbar_app.dart';
import 'package:job_connect/config/widgets/custom_app_bar_title_large.dart';
import 'package:job_connect/config/widgets/custom_search_bar.dart';
import 'package:job_connect/config/widgets/unfocus_widget.dart';
import 'package:job_connect/features/mini_social/model/friend_model.dart';
import 'package:collection/collection.dart';
import 'package:job_connect/features/mini_social/view_model/conversation_view_model.dart';
import 'package:job_connect/features/mini_social/view_model/social_connection_view_model.dart';
import 'package:job_connect/features/profile/view_model/user_view_model.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';

class SocialCreateGroupChatScreen extends StatefulWidget {
  final String idUser;
  final bool isLoggedIn;

  const SocialCreateGroupChatScreen({
    super.key,
    required this.idUser,
    required this.isLoggedIn,
  });

  @override
  State<SocialCreateGroupChatScreen> createState() => _SocialCreateGroupChatScreenState();
}

class _SocialCreateGroupChatScreenState extends State<SocialCreateGroupChatScreen> {
  final TextEditingController _searchController = TextEditingController();
  final Set<String> _selectedFriendIds = {};
  bool _isCreating = false;

  late ConversationViewModel conversationVm;
  late SocialConnectionViewModel socialConnectionVm;
  late UserViewModel userVm;

  @override
  void initState() {
    super.initState();
    conversationVm = context.read<ConversationViewModel>();
    socialConnectionVm = context.read<SocialConnectionViewModel>();
    userVm = context.read<UserViewModel>();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (socialConnectionVm.friends.isEmpty && !socialConnectionVm.isLoading) {
        await socialConnectionVm.getFriends(userId: widget.idUser);
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _toggleFriendSelection(String friendId) {
    setState(() {
      if (_selectedFriendIds.contains(friendId)) {
        _selectedFriendIds.remove(friendId);
      } else {
        _selectedFriendIds.add(friendId);
      }
    });
  }

  Future<void> _createGroupChat() async {
    if (_selectedFriendIds.isEmpty) {
      SnackbarApp.show(
        context,
        title: 'Thông báo',
        message: 'Vui lòng chọn ít nhất 1 người để tạo nhóm chat',
        backgroundColor: BackgroundColors.backgroundWarningPrimary,
      );
      return;
    }

    setState(() => _isCreating = true);

    try {
      // Tạo danh sách memberIds bao gồm cả user hiện tại và các bạn bè đã chọn
      final memberIds = [widget.idUser, ..._selectedFriendIds.toList()];

      final conversation = await conversationVm.createConversation(memberIds: memberIds);

      if (!mounted) return;

      if (conversation != null) {
        // Lấy thông tin user để hiển thị trong chat detail
        final currentUser = userVm.currentUser;
        final otherUsers = await Future.wait(
          _selectedFriendIds.map((id) => userVm.getViewUser(id)),
        );

        // Tạo tên nhóm từ tên các thành viên
        final groupName = otherUsers
            .where((u) => u != null)
            .map((u) => u!.userName)
            .join(', ');

        // Navigate đến màn hình chat detail
        context.pop(); // Đóng màn hình tạo nhóm
        context.push(
          '/social/messenger-detail',
          extra: {
            'isLoggedIn': widget.isLoggedIn,
            'idUser': widget.idUser,
            'conversationId': conversation.idConversation,
            'otherUserName': groupName,
            'otherUserId': _selectedFriendIds.first, // Dùng ID đầu tiên làm otherUserId
            'otherUserAvatar': otherUsers.firstOrNull?.avatarUrl ?? AppImages.defaultAvatar,
            'currentUserAvatar': currentUser?.avatarUrl ?? AppImages.defaultAvatar,
          },
        );

        SnackbarApp.show(
          context,
          title: 'Thành công',
          message: 'Đã tạo nhóm chat thành công',
          backgroundColor: BackgroundColors.backgroundSuccessPrimary,
        );
      } else {
        SnackbarApp.show(
          context,
          title: 'Lỗi',
          message: conversationVm.errorMessage ?? 'Không thể tạo nhóm chat',
          backgroundColor: BackgroundColors.backgroundErrorPrimary,
        );
      }
    } catch (e) {
      if (mounted) {
        SnackbarApp.show(
          context,
          title: 'Lỗi',
          message: 'Không thể tạo nhóm chat: ${e.toString()}',
          backgroundColor: BackgroundColors.backgroundErrorPrimary,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isCreating = false);
      }
    }
  }

  List<FriendModel> _getFilteredFriends() {
    final keyword = _searchController.text.toLowerCase();
    final friends = socialConnectionVm.friends;

    if (keyword.isEmpty) return friends;

    return friends.where((friend) {
      return friend.name.toLowerCase().contains(keyword);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const CustomAppbarTitleLarge(title: 'Tạo nhóm chat'),
      body: UnfocusWidget(
        child: Column(
          children: [
            // Search bar
            Padding(
              padding: EdgeInsets.all(16.w),
              child: CustomSearchBar(
                controller: _searchController,
                hintText: 'Tìm kiếm bạn bè',
                borderRadius: 20.r,
                onChanged: (_) => setState(() {}),
              ),
            ),

            // Selected count
            if (_selectedFriendIds.isNotEmpty)
              Container(
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
                color: theme.primaryColor.withValues(alpha: 0.1),
                child: Row(
                  children: [
                    Icon(Icons.group, size: 20.sp, color: theme.primaryColor),
                    SizedBox(width: 8.w),
                    Text(
                      'Đã chọn ${_selectedFriendIds.length} người',
                      style: TextStyle(
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w600,
                        color: theme.primaryColor,
                      ),
                    ),
                  ],
                ),
              ),

            // Friends list
            Expanded(
              child: Consumer<SocialConnectionViewModel>(
                builder: (context, vm, _) {
                  if (vm.isLoading) {
                    return _buildShimmer();
                  }

                  final filteredFriends = _getFilteredFriends();

                  if (filteredFriends.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.people_outline, size: 64.sp, color: Colors.grey[400]),
                          SizedBox(height: 16.h),
                          Text(
                            vm.friends.isEmpty
                                ? 'Bạn chưa có bạn bè nào'
                                : 'Không tìm thấy bạn bè',
                            style: TextStyle(fontSize: 16.sp, color: Colors.grey[600]),
                          ),
                        ],
                      ),
                    );
                  }

                  return ListView.separated(
                    padding: EdgeInsets.all(16.w),
                    itemCount: filteredFriends.length,
                    separatorBuilder: (_, __) => SizedBox(height: 12.h),
                    itemBuilder: (context, index) {
                      final friend = filteredFriends[index];
                      final isSelected = _selectedFriendIds.contains(friend.id);

                      return _buildFriendItem(friend, isSelected, theme);
                    },
                  );
                },
              ),
            ),

            // Create button
            Container(
              padding: EdgeInsets.all(16.w),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 4,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isCreating ? null : _createGroupChat,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.primaryColor,
                    padding: EdgeInsets.symmetric(vertical: 14.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                  ),
                  child: _isCreating
                      ? SizedBox(
                          height: 20.h,
                          width: 20.w,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : Text(
                          'Tạo nhóm chat',
                          style: TextStyle(
                            fontSize: 16.sp,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFriendItem(FriendModel friend, bool isSelected, ThemeData theme) {
    return InkWell(
      onTap: () => _toggleFriendSelection(friend.id),
      borderRadius: BorderRadius.circular(12.r),
      child: Container(
        padding: EdgeInsets.all(12.w),
        decoration: BoxDecoration(
          color: isSelected ? theme.primaryColor.withValues(alpha: 0.1) : Colors.white,
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(
            color: isSelected ? theme.primaryColor : Colors.grey[300]!,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Stack(
              children: [
                CircleAvatar(
                  radius: 28.r,
                  backgroundImage: ImageUtils.getImageProvider(friend.avatar),
                ),
                if (isSelected)
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      padding: EdgeInsets.all(4.w),
                      decoration: BoxDecoration(
                        color: theme.primaryColor,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: Icon(
                        Icons.check,
                        size: 16.sp,
                        color: Colors.white,
                      ),
                    ),
                  ),
              ],
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    friend.name,
                    style: TextStyle(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w600,
                      color: isSelected ? theme.primaryColor : Colors.black87,
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              Icon(
                Icons.check_circle,
                color: theme.primaryColor,
                size: 24.sp,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildShimmer() {
    return ListView.separated(
      padding: EdgeInsets.all(16.w),
      itemCount: 6,
      separatorBuilder: (_, __) => SizedBox(height: 12.h),
      itemBuilder: (_, __) => Shimmer.fromColors(
        baseColor: Colors.grey[300]!,
        highlightColor: Colors.grey[100]!,
        child: Container(
          padding: EdgeInsets.all(12.w),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12.r),
          ),
          child: Row(
            children: [
              Container(
                width: 56.w,
                height: 56.w,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Container(
                  height: 16.h,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

