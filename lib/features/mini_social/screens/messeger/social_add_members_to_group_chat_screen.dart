import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:job_connect/config/constant/app_colors.dart';
import 'package:job_connect/config/utils/image_url.dart';
import 'package:job_connect/config/utils/snackbar_app.dart';
import 'package:job_connect/config/widgets/custom_app_bar_title_large.dart';
import 'package:job_connect/config/widgets/custom_search_bar.dart';
import 'package:job_connect/config/widgets/unfocus_widget.dart';
import 'package:job_connect/features/mini_social/model/friend_model.dart';
import 'package:job_connect/features/mini_social/view_model/conversation_view_model.dart';
import 'package:job_connect/features/mini_social/view_model/social_connection_view_model.dart';
import 'package:job_connect/features/profile/view_model/user_view_model.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';

class SocialAddMembersToGroupChatScreen extends StatefulWidget {
  final String conversationId;
  final String idUser;
  final bool isLoggedIn;

  const SocialAddMembersToGroupChatScreen({
    super.key,
    required this.conversationId,
    required this.idUser,
    required this.isLoggedIn,
  });

  @override
  State<SocialAddMembersToGroupChatScreen> createState() => _SocialAddMembersToGroupChatScreenState();
}

class _SocialAddMembersToGroupChatScreenState extends State<SocialAddMembersToGroupChatScreen> {
  final TextEditingController _searchController = TextEditingController();
  final Set<String> _selectedFriendIds = {};
  bool _isAdding = false;
  List<String> _existingMemberIds = [];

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
      // Lấy danh sách thành viên hiện có trong conversation
      final conversation = conversationVm.getConversationById(widget.conversationId);
      if (conversation != null) {
        _existingMemberIds = List<String>.from(conversation.members);
      }

      // Load danh sách bạn bè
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

  Future<void> _addMembersToGroup() async {
    if (_selectedFriendIds.isEmpty) {
      SnackbarApp.show(
        context,
        title: 'Thông báo',
        message: 'Vui lòng chọn ít nhất 1 người để thêm vào nhóm',
        backgroundColor: BackgroundColors.backgroundWarningPrimary,
      );
      return;
    }

    setState(() => _isAdding = true);

    try {
      // Chuyển danh sách friend IDs thành chuỗi (theo format API yêu cầu)
      final userIds = _selectedFriendIds.join(',');

      await conversationVm.addMembers(
        conversationId: widget.conversationId,
        userIds: userIds,
      );

      if (!mounted) return;

      if (conversationVm.errorMessage == null) {
        // Refresh danh sách conversations
        await conversationVm.fetchConversationsByUser(userId: widget.idUser);

        // Quay lại màn hình trước
        context.pop();

        SnackbarApp.show(
          context,
          title: 'Thành công',
          message: 'Đã thêm ${_selectedFriendIds.length} thành viên vào nhóm chat',
          backgroundColor: BackgroundColors.backgroundSuccessPrimary,
        );
      } else {
        SnackbarApp.show(
          context,
          title: 'Lỗi',
          message: conversationVm.errorMessage ?? 'Không thể thêm thành viên',
          backgroundColor: BackgroundColors.backgroundErrorPrimary,
        );
      }
    } catch (e) {
      if (mounted) {
        SnackbarApp.show(
          context,
          title: 'Lỗi',
          message: 'Không thể thêm thành viên: ${e.toString()}',
          backgroundColor: BackgroundColors.backgroundErrorPrimary,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isAdding = false);
      }
    }
  }

  List<FriendModel> _getFilteredFriends() {
    final keyword = _searchController.text.toLowerCase();
    final friends = socialConnectionVm.friends;

    // Lọc ra những bạn bè chưa có trong nhóm
    final availableFriends = friends.where((friend) {
      return !_existingMemberIds.contains(friend.id);
    }).toList();

    if (keyword.isEmpty) return availableFriends;

    return availableFriends.where((friend) {
      return friend.name.toLowerCase().contains(keyword);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const CustomAppbarTitleLarge(title: 'Thêm thành viên'),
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
                                : _existingMemberIds.length >= vm.friends.length
                                    ? 'Tất cả bạn bè đã có trong nhóm'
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

            // Add button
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
                  onPressed: _isAdding ? null : _addMembersToGroup,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.primaryColor,
                    padding: EdgeInsets.symmetric(vertical: 14.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                  ),
                  child: _isAdding
                      ? SizedBox(
                          height: 20.h,
                          width: 20.w,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : Text(
                          'Thêm vào nhóm',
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

