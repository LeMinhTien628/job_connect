import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:job_connect/config/constant/app_colors.dart';
import 'package:job_connect/config/constant/app_images.dart';
import 'package:job_connect/config/utils/dialog_utils.dart';
import 'package:job_connect/config/utils/image_url.dart';
import 'package:job_connect/config/utils/snackbar_app.dart';
import 'package:job_connect/config/widgets/custom_app_bar_title_large.dart';
import 'package:job_connect/config/widgets/custom_search_bar.dart';
import 'package:job_connect/config/widgets/unfocus_widget.dart';
import 'package:job_connect/features/mini_social/model/conversation_model.dart';
import 'package:job_connect/features/mini_social/view_model/conversation_view_model.dart';
import 'package:job_connect/features/profile/model/user_model.dart';
import 'package:job_connect/features/profile/view_model/user_view_model.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';

class SocialManageGroupChatMembersScreen extends StatefulWidget {
  final String conversationId;
  final String idUser;
  final bool isLoggedIn;

  const SocialManageGroupChatMembersScreen({
    super.key,
    required this.conversationId,
    required this.idUser,
    required this.isLoggedIn,
  });

  @override
  State<SocialManageGroupChatMembersScreen> createState() => _SocialManageGroupChatMembersScreenState();
}

class _SocialManageGroupChatMembersScreenState extends State<SocialManageGroupChatMembersScreen> {
  final TextEditingController _searchController = TextEditingController();
  bool _isLoading = true;
  List<String> _memberIds = [];
  List<UserModel> _members = [];
  ConversationModel? _conversation;

  late ConversationViewModel conversationVm;
  late UserViewModel userVm;

  @override
  void initState() {
    super.initState();
    conversationVm = context.read<ConversationViewModel>();
    userVm = context.read<UserViewModel>();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _loadData();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    try {
      // Lấy conversation để có danh sách members
      _conversation = conversationVm.getConversationById(widget.conversationId);
      
      if (_conversation != null) {
        _memberIds = List<String>.from(_conversation!.members);
      } else {
        // Nếu không tìm thấy trong local, fetch từ API
        _memberIds = await conversationVm.getConversationMembers(conversationId: widget.conversationId);
      }

      // Fetch thông tin user cho mỗi member
      _members = [];
      for (var memberId in _memberIds) {
        final user = await userVm.getViewUser(memberId);
        if (user != null) {
          _members.add(user);
        }
      }
    } catch (e) {
      // Handle error
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  bool _isGroupOwner() {
    // Quản trị viên là người tạo conversation (member đầu tiên trong danh sách)
    // Hoặc có thể dựa vào createdAt - người đầu tiên join
    if (_conversation == null || _memberIds.isEmpty) return false;
    
    // Giả sử Quản trị viên là member đầu tiên trong danh sách
    // Hoặc có thể kiểm tra theo logic khác tùy vào API
    return _memberIds.isNotEmpty && _memberIds.first == widget.idUser;
  }

  bool _canRemoveMember(String memberId) {
    // Chỉ Quản trị viên mới có thể xóa thành viên
    // Không thể xóa chính mình
    return _isGroupOwner() && memberId != widget.idUser;
  }

  Future<void> _onRemoveMember(UserModel member) async {
    // Kiểm tra quyền trước khi hiển thị dialog
    if (!_canRemoveMember(member.idUser)) {
      SnackbarApp.show(
        context,
        title: 'Thông báo',
        message: 'Bạn không có quyền xóa thành viên này',
        backgroundColor: BackgroundColors.backgroundWarningPrimary,
      );
      return;
    }

    // Hiển thị dialog xác nhận
    DialogUtils.showConfirmationDialog(
      context: context,
      title: "Xóa thành viên",
      message: "Bạn có chắc chắn muốn xóa ${member.userName} khỏi nhóm chat không?",
      icon: Icons.person_remove,
      iconColor: Colors.red,
      confirmButtonColor: Colors.red,
      backgroundColor: BackgroundColors.backgroundErrorPrimary,
      onConfirm: () async {
        // Thực hiện xóa
        await conversationVm.removeMember(
          conversationId: widget.conversationId,
          userId: member.idUser,
        );

        if (!mounted) return;

        if (conversationVm.errorMessage == null) {
          // Reload danh sách
          await _loadData();
          
          SnackbarApp.show(
            context,
            title: 'Thành công',
            message: 'Đã xóa ${member.userName} khỏi nhóm chat',
            backgroundColor: BackgroundColors.backgroundSuccessPrimary,
          );
        } else {
          SnackbarApp.show(
            context,
            title: 'Lỗi',
            message: conversationVm.errorMessage ?? 'Không thể xóa thành viên',
            backgroundColor: BackgroundColors.backgroundErrorPrimary,
          );
        }
      },
    );
  }

  List<UserModel> _getFilteredMembers() {
    final keyword = _searchController.text.toLowerCase();
    if (keyword.isEmpty) return _members;

    return _members.where((member) {
      return member.userName.toLowerCase().contains(keyword) ||
          (member.email.toLowerCase().contains(keyword));
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isGroupOwner = _isGroupOwner();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const CustomAppbarTitleLarge(title: 'Thành viên nhóm chat'),
      body: UnfocusWidget(
        child: Column(
          children: [
            // Search bar
            Padding(
              padding: EdgeInsets.all(16.w),
              child: CustomSearchBar(
                controller: _searchController,
                hintText: 'Tìm kiếm thành viên',
                borderRadius: 20.r,
                onChanged: (_) => setState(() {}),
              ),
            ),

            // Member count
            Container(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
              color: theme.primaryColor.withValues(alpha: 0.1),
              child: Row(
                children: [
                  Icon(Icons.group, size: 20.sp, color: theme.primaryColor),
                  SizedBox(width: 8.w),
                  Text(
                    '${_members.length} thành viên',
                    style: TextStyle(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w600,
                      color: theme.primaryColor,
                    ),
                  ),
                  if (isGroupOwner) ...[
                    Spacer(),
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                      decoration: BoxDecoration(
                        color: theme.primaryColor,
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                      child: Text(
                        'Quản trị viên',
                        style: TextStyle(
                          fontSize: 12.sp,
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // Members list
            Expanded(
              child: _isLoading
                  ? _buildShimmer()
                  : _getFilteredMembers().isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.people_outline, size: 64.sp, color: Colors.grey[400]),
                              SizedBox(height: 16.h),
                              Text(
                                _searchController.text.isEmpty
                                    ? 'Chưa có thành viên'
                                    : 'Không tìm thấy thành viên',
                                style: TextStyle(fontSize: 16.sp, color: Colors.grey[600]),
                              ),
                            ],
                          ),
                        )
                      : ListView.separated(
                          padding: EdgeInsets.all(16.w),
                          itemCount: _getFilteredMembers().length,
                          separatorBuilder: (_, __) => SizedBox(height: 12.h),
                          itemBuilder: (context, index) {
                            final member = _getFilteredMembers()[index];
                            final isOwner = _memberIds.isNotEmpty && _memberIds.first == member.idUser;
                            final canRemove = _canRemoveMember(member.idUser);

                            return _buildMemberItem(member, isOwner, canRemove, theme);
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMemberItem(UserModel member, bool isOwner, bool canRemove, ThemeData theme) {
    final isMe = member.idUser == widget.idUser;

    return Container(
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(
          color: isOwner ? theme.primaryColor : Colors.grey[300]!,
          width: isOwner ? 2 : 1,
        ),
      ),
      child: Row(
        children: [
          Stack(
            children: [
              CircleAvatar(
                radius: 28.r,
                backgroundImage: ImageUtils.getImageProvider(member.avatarUrl ?? AppImages.defaultAvatar),
              ),
              if (isOwner)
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
                      Icons.star,
                      size: 14.sp,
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
                Row(
                  children: [
                    Text(
                      member.userName,
                      style: TextStyle(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w600,
                        color: isOwner ? theme.primaryColor : Colors.black87,
                      ),
                    ),
                    if (isMe) ...[
                      SizedBox(width: 8.w),
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
                        decoration: BoxDecoration(
                          color: Colors.grey[300],
                          borderRadius: BorderRadius.circular(8.r),
                        ),
                        child: Text(
                          'Bạn',
                          style: TextStyle(fontSize: 11.sp, color: Colors.grey[700]),
                        ),
                      ),
                    ],
                    if (isOwner) ...[
                      SizedBox(width: 8.w),
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
                        decoration: BoxDecoration(
                          color: theme.primaryColor.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(8.r),
                        ),
                        child: Text(
                          'Quản trị viên',
                          style: TextStyle(fontSize: 11.sp, color: theme.primaryColor, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ],
                ),
                SizedBox(height: 4.h),
                Text(
                  member.email,
                  style: TextStyle(fontSize: 12.sp, color: Colors.grey[600]),
                ),
              ],
            ),
          ),
          // Nút xóa - chỉ hiển thị khi có quyền xóa
          if (canRemove)
            GestureDetector(
              onTap: () => _onRemoveMember(member),
              child: Container(
                margin: EdgeInsets.only(left: 8.w),
                padding: EdgeInsets.all(10.w),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8.r),
                  border: Border.all(
                    color: Colors.red.withValues(alpha: 0.3),
                    width: 1,
                  ),
                ),
                child: Icon(
                  Icons.delete_outline, 
                  size: 22.sp, 
                  color: Colors.red,
                ),
              ),
            ),
        ],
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(height: 16.h, width: double.infinity, color: Colors.white, margin: EdgeInsets.only(bottom: 4.h)),
                    Container(height: 12.h, width: 150.w, color: Colors.white),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

