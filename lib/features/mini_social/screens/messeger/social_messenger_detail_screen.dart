import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:job_connect/config/constant/app_images.dart';
import 'package:job_connect/config/enum/messenger_type.dart';
import 'package:job_connect/config/utils/dialog_utils.dart';
import 'package:job_connect/config/utils/get_adaptive_back_icon.dart';
import 'package:job_connect/config/utils/pick_image.dart';
import 'package:job_connect/config/widgets/custom_input_field.dart';
import 'package:job_connect/config/widgets/unfocus_widget.dart';
import 'package:job_connect/features/mini_social/widgets/bottom_sheet/message_action_bottom_sheet.dart';
import 'package:job_connect/features/mini_social/widgets/social_messenger/chat_message_item.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:job_connect/config/utils/image_url.dart';
import 'package:job_connect/features/mini_social/view_model/message_view_model.dart';
import 'package:job_connect/features/mini_social/view_model/conversation_view_model.dart';
import 'package:job_connect/features/mini_social/view_model/social_connection_view_model.dart';
import 'package:job_connect/features/profile/view_model/user_view_model.dart';
import 'package:job_connect/features/mini_social/model/message_model.dart';
import 'package:job_connect/features/mini_social/model/social_connection_model.dart';
import 'package:job_connect/config/enum/friend_status.dart';
import 'package:job_connect/config/utils/snackbar_app.dart';
import 'package:job_connect/config/constant/app_colors.dart';

class SocialMessengerDetailScreen extends StatefulWidget {
  final bool isLoggedIn;
  final String idUser;
  final String otherUserId;
  final String conversationId;
  final String otherUserName;
  final String? otherUserAvatar;
  final String? currentUserAvatar;

  const SocialMessengerDetailScreen({
    super.key,
    required this.isLoggedIn,
    required this.idUser,
    required this.otherUserId,
    required this.conversationId,
    required this.otherUserName,
    this.otherUserAvatar,
    this.currentUserAvatar,
  });

  @override
  State<SocialMessengerDetailScreen> createState() => _SocialMessengerDetailScreenState();
}

class _SocialMessengerDetailScreenState extends State<SocialMessengerDetailScreen> {
  final TextEditingController _inputController = TextEditingController();
  final TextEditingController _editController = TextEditingController();
  File? _pickedImage; // ảnh preview
  File? _pickedFile;
  int? _editingMsgIndex;
  int? _selectedMsgIndex;
  final List<MessageModel> _pinnedMessages = [];

  bool _isPinnedExpanded = true;
  bool _isLoadingFriendAction = false;
  late MessageViewModel msgVm;
  late ConversationViewModel conversationVm;
  late SocialConnectionViewModel socialConnectionVm;
  late UserViewModel userVm;
  
  // List các icon emoji phổ biến
  final List<String> _icons = [
    '👍', '❤️', '😂', '😮', '😢', '🙏', '🔥', '💯',
    '🎉', '👏', '😍', '🤔', '😎', '🥳', '💪', '✨',
    '😊', '😁', '😅', '🤗', '😴', '🤤', '😋', '😇',
    '🤩', '🥰', '😘', '😗', '🤪', '😝', '😜', '🤓'
  ];

  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    msgVm = context.read<MessageViewModel>();
    conversationVm = context.read<ConversationViewModel>();
    socialConnectionVm = context.read<SocialConnectionViewModel>();
    userVm = context.read<UserViewModel>();
    
    msgVm.joinConversation(widget.conversationId);
    _fetchMessages();
    if (widget.idUser != widget.otherUserId) {
      msgVm.markMessagesAsRead(
        conversationId: widget.conversationId,
        readerId: widget.idUser,
      );
    }

    // Load connections để kiểm tra trạng thái bạn bè
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!_isGroupChat()) {
        await socialConnectionVm.loadAllConnections(userId: widget.idUser);
      }
    });

    // Listener để scroll khi có tin nhắn mới realtime
    msgVm.addListener(_scrollOnNewMessage);
  }

  void _scrollOnNewMessage() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    // Gọi leaveConversation nhưng không await (dispose không thể async)
    // leaveConversation đã được sửa để không throw exception khi Hub chưa connected
    msgVm.leaveConversation(widget.conversationId).catchError((error) {
      // Ignore errors khi dispose để tránh crash
      print('Error leaving conversation in dispose: $error');
    });
    msgVm.removeListener(_scrollOnNewMessage);
    _inputController.dispose();
    _editController.dispose();
    super.dispose();
  }

  Future<void> _fetchMessages() async {
    // Xóa dữ liệu cũ trước khi fetch
    msgVm.clearMessages(widget.conversationId);
    await msgVm.fetchMessages(conversationId: widget.conversationId);
    _scrollOnNewMessage();
  }

  /// Gửi text hoặc ảnh hoặc file
  Future<void> _onSendMessage() async {
    final text = _inputController.text.trim();

    // 1. Gửi ảnh nếu có
    if (_pickedImage != null) {
      try {
        final fileUrl = await msgVm.uploadFile(
          file: _pickedImage!, 
          messageType: MessengerType.image.name
        ); // upload ảnh lên Appwrite(_pickedImage!.path);

        await msgVm.sendMessageViaSignalR(
          conversationId: widget.conversationId,
          content: _pickedImage!.path.split("/").last,
          messageType: MessengerType.image.name,
          fileUrl: fileUrl,
          fileName: _pickedImage!.path.split("/").last,
          fileSize: await _pickedImage!.length(),
        );

        setState(() => _pickedImage = null);
        _scrollOnNewMessage();
      } catch (e) {
        if (mounted) {
          SnackbarApp.show(
            context,
            title: 'Lỗi',
            message: 'Không thể gửi ảnh. ${e.toString().contains('Hub not connected') || e.toString().contains('Kết nối') ? 'Kết nối đến server đã bị ngắt. Vui lòng thử lại.' : e.toString()}',
            backgroundColor: AppColors.error,
          );
        }
      }
    }

    // 2. Gửi file nếu có
    if (_pickedFile != null) {
      try {
        final fileUrl = await msgVm.uploadFile(
          file: _pickedFile!,
          messageType: MessengerType.file.name,
        ); // upload file lên Appwrite

        await msgVm.sendMessageViaSignalR(
          conversationId: widget.conversationId,
          content: _pickedFile!.path.split("/").last,
          messageType: MessengerType.file.name,
          fileUrl: fileUrl,
          fileName: _pickedFile!.path.split("/").last,
          fileSize: await _pickedFile!.length(),
        );

        setState(() => _pickedFile = null);
        _scrollOnNewMessage();
      } catch (e) {
        if (mounted) {
          SnackbarApp.show(
            context,
            title: 'Lỗi',
            message: 'Không thể gửi file. ${e.toString().contains('Hub not connected') || e.toString().contains('Kết nối') ? 'Kết nối đến server đã bị ngắt. Vui lòng thử lại.' : e.toString()}',
            backgroundColor: AppColors.error,
          );
        }
      }
    }

    // 3. Gửi text
    if (text.isNotEmpty) {
      try {
        await msgVm.sendMessageViaSignalR(
          conversationId: widget.conversationId,
          content: text,
          messageType: MessengerType.text.name,
        );

        _inputController.clear();
        _scrollOnNewMessage();
      } catch (e) {
        if (mounted) {
          SnackbarApp.show(
            context,
            title: 'Lỗi',
            message: 'Không thể gửi tin nhắn. ${e.toString().contains('Hub not connected') || e.toString().contains('Kết nối') ? 'Kết nối đến server đã bị ngắt. Vui lòng thử lại.' : e.toString()}',
            backgroundColor: AppColors.error,
          );
        }
      }
    }
  }

  void _startEditMessage(int index) {
    final messages = msgVm.getMessages(widget.conversationId);
    final msg = messages[index];
    if (msg.idSender != widget.idUser) return;
    _editController.text = msg.content;
    setState(() => _editingMsgIndex = index);
  }

  Future<void> _recallMessage(int index) async {
    final messages = msgVm.getMessages(widget.conversationId);
    final msg = messages[index];
    if (msg.idSender != widget.idUser) return;

    // Gọi API để xóa tin nhắn, sau đó update local thành "Đã thu hồi tin nhắn"
    await msgVm.deleteMessage(
      messageId: msg.idMessage,
      userId: widget.idUser,
      conversationId: widget.conversationId,
    );
  }

  void _showMessageOptions(BuildContext context, MessageModel msg) {
    final messages = msgVm.getMessages(widget.conversationId);
    final index = messages.indexOf(msg);

    MessageActionSheet.show(
      context,
      isPinned: _pinnedMessages.contains(msg),
      isOwnMessage: msg.idSender == widget.idUser,
      onPinToggle: () {
        setState(() {
          if (_pinnedMessages.contains(msg)) {
            _pinnedMessages.remove(msg);
          } else {
            _pinnedMessages.add(msg);
          }
        });
      },
      onRecall: () async {
        if (index != -1) await _recallMessage(index);
      },
      onEdit: () {
        if (index != -1) _startEditMessage(index);
      },
    );
  }

  /// Pick ảnh chỉ preview
  Future<void> _onPickImage(ImageSource source) async {
    final Uint8List? bytes = await pickImage(context, imageSource: source);
    if (bytes != null) {
      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/${DateTime.now().millisecondsSinceEpoch}.jpg');
      await file.writeAsBytes(bytes);
      setState(() {
        _pickedImage = file;
      });
    }
  }

  Future<void> _onPickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.any,
      allowMultiple: false,
    );

    if (result != null && result.files.isNotEmpty) {
      final file = File(result.files.first.path!);
      setState(() {
        _pickedFile = file;
      });
    }
  }

  void _onOpenProfile(String idUser) {
    context.push('/social/profile', extra: {'idUser': idUser});
  }

  void _showIconPicker() {
    showModalBottomSheet(
      context: context,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (context) => Container(
        padding: EdgeInsets.all(16.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Chọn icon',
              style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 16.h),
            GridView.builder(
              shrinkWrap: true,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 8,
                crossAxisSpacing: 8.w,
                mainAxisSpacing: 8.h,
              ),
              itemCount: _icons.length,
              itemBuilder: (context, index) {
                final icon = _icons[index];
                return GestureDetector(
                  onTap: () {
                    // Chèn icon vào vị trí con trỏ trong text controller
                    final text = _inputController.text;
                    final selection = _inputController.selection;
                    // Đảm bảo cursorPosition hợp lệ (>= 0)
                    final cursorPosition = selection.baseOffset >= 0 
                        ? selection.baseOffset 
                        : text.length;
                    
                    // Chèn icon vào vị trí con trỏ
                    final newText = text.substring(0, cursorPosition) + 
                                   icon + 
                                   text.substring(cursorPosition);
                    
                    // Cập nhật text và di chuyển con trỏ sau icon vừa chèn
                    _inputController.text = newText;
                    _inputController.selection = TextSelection.collapsed(
                      offset: cursorPosition + icon.length,
                    );
                    
                    Navigator.pop(context);
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                    child: Center(
                      child: Text(
                        icon,
                        style: TextStyle(fontSize: 24.sp),
                      ),
                    ),
                  ),
                );
              },
            ),
            SizedBox(height: 16.h),
          ],
        ),
      ),
    );
  }

  void _onDeleteConversation() {
    DialogUtils.showConfirmationDialog(
      context: context,
      title: "Xóa cuộc trò chuyện",
      message: "Bạn có chắc chắn muốn xóa cuộc trò chuyện này không?",
      icon: Icons.delete_forever_rounded,
      onConfirm: () async {
        conversationVm.removeConversation(widget.conversationId);
        await conversationVm.removeMember(
          conversationId: widget.conversationId,
          userId: widget.idUser,
        );
        if (mounted) {
          context.pop();
          SnackbarApp.show(
            context,
            title: 'Thành công',
            message: 'Đã xóa cuộc trò chuyện',
            backgroundColor: BackgroundColors.backgroundSuccessPrimary,
          );
        }
      },
    );
  }

  void _onCreateGroupChat() {
    context.push(
      '/social/create-group-chat',
      extra: {
        'idUser': widget.idUser,
        'isLoggedIn': widget.isLoggedIn,
      },
    );
  }

  void _onViewGroupMembers() {
    context.push(
      '/social/manage-group-chat-members',
      extra: {
        'conversationId': widget.conversationId,
        'idUser': widget.idUser,
        'isLoggedIn': widget.isLoggedIn,
      },
    );
  }

  bool _isGroupChat() {
    // Kiểm tra xem có phải là nhóm chat không (nhiều hơn 2 thành viên)
    final conversation = conversationVm.getConversationById(widget.conversationId);
    return conversation != null && conversation.members.length > 2;
  }

  /// Tính trạng thái bạn bè
  FriendStatus _getFriendStatus() {
    if (socialConnectionVm.friends.any((f) => f.id == widget.otherUserId)) {
      return FriendStatus.friend;
    } else if (socialConnectionVm.sentRequests.any((r) => r.idUser2 == widget.otherUserId)) {
      return FriendStatus.requestSent;
    } else if (socialConnectionVm.requests.any((r) => r.idUser1 == widget.otherUserId)) {
      return FriendStatus.requestReceived;
    }
    return FriendStatus.notFriend;
  }

  /// Xử lý action bạn bè
  Future<void> _handleFriendAction(FriendStatus action) async {
    setState(() => _isLoadingFriendAction = true);

    final request = SocialConnectionRequest(
      fromUserId: widget.idUser,
      toUserId: widget.otherUserId,
    );

    try {
      switch (action) {
        case FriendStatus.friend:
          await socialConnectionVm.unfriend(
            userId1: widget.idUser,
            userId2: widget.otherUserId,
          );
          break;
        case FriendStatus.requestSent:
          await socialConnectionVm.cancelRequest(request: request);
          break;
        case FriendStatus.requestReceived:
          await socialConnectionVm.acceptRequest(request: request);
          break;
        case FriendStatus.notFriend:
          await socialConnectionVm.sendRequest(request: request);
          break;
      }
      
      await socialConnectionVm.loadAllConnections(userId: widget.idUser);
      
      if (mounted) {
        SnackbarApp.show(
          context,
          title: 'Thành công',
          message: action == FriendStatus.notFriend 
              ? 'Đã gửi lời mời kết bạn' 
              : action == FriendStatus.requestReceived
                  ? 'Đã chấp nhận lời mời kết bạn'
                  : 'Thao tác thành công',
          backgroundColor: BackgroundColors.backgroundSuccessPrimary,
        );
        setState(() {});
      }
    } catch (e) {
      if (mounted) {
        SnackbarApp.show(
          context,
          title: 'Lỗi',
          message: 'Không thể thực hiện thao tác: ${e.toString()}',
          backgroundColor: BackgroundColors.backgroundErrorPrimary,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoadingFriendAction = false);
      }
    }
  }

  /// Widget hiển thị khi chưa có tin nhắn
  Widget _buildEmptyState(ThemeData theme) {
    final friendStatus = _getFriendStatus();
    final isGroup = _isGroupChat();

    if (isGroup) {
      // Lấy danh sách thành viên trong nhóm
      final conversation = conversationVm.getConversationById(widget.conversationId);
      final members = conversation?.members ?? [];
      final otherMembers = members.where((id) => id != widget.idUser).toList();
      
      // Lấy thông tin user cho các thành viên
      final memberUsers = <String, String>{}; // id -> avatarUrl
      for (var memberId in otherMembers) {
        try {
          final user = userVm.users.firstWhere((u) => u.idUser == memberId);
          memberUsers[memberId] = user.avatarUrl ?? AppImages.defaultAvatar;
        } catch (_) {
          memberUsers[memberId] = AppImages.defaultAvatar;
        }
      }
      
      // Hiển thị tối đa 3 avatar + 1 ô "Thêm thành viên" + 1 ô "+n"
      final displayMembers = otherMembers.take(3).toList();
      final remainingCount = otherMembers.length > 3 ? otherMembers.length - 3 : 0;
      
      // Nếu là group chat, hiển thị text giới thiệu với avatar grid
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 16.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Tên nhóm
            Text(
              widget.otherUserName,
              style: TextStyle(
                fontSize: 20.sp,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            SizedBox(height: 16.h),
            
            // Avatar grid 4x4
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                crossAxisSpacing: 12.w,
                mainAxisSpacing: 12.h,
                childAspectRatio: 1,
              ),
              itemCount: displayMembers.length + (remainingCount > 0 ? 1 : 0) + 1, // +1 cho "Thêm thành viên"
              itemBuilder: (context, index) {
                // Item "Thêm thành viên" (luôn ở cuối)
                if (index == displayMembers.length + (remainingCount > 0 ? 1 : 0)) {
                  return GestureDetector(
                    onTap: _onViewGroupMembers,
                    child: Container(
                      decoration: BoxDecoration(
                        color: theme.primaryColor.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: theme.primaryColor,
                          width: 2.w,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.person_add,
                            color: theme.primaryColor,
                            size: 24.sp,
                          ),
                          SizedBox(height: 4.h),
                          Text(
                            'Thêm',
                            style: TextStyle(
                              fontSize: 10.sp,
                              color: theme.primaryColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                
                // Ô "+n" nếu có nhiều hơn 3 thành viên
                if (index == displayMembers.length && remainingCount > 0) {
                  return Container(
                    decoration: BoxDecoration(
                      color: Colors.grey.shade200,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.grey.shade400,
                        width: 2.w,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        '+$remainingCount',
                        style: TextStyle(
                          fontSize: 14.sp,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey.shade700,
                        ),
                      ),
                    ),
                  );
                }
                
                // Avatar của thành viên
                final memberId = displayMembers[index];
                final avatarUrl = memberUsers[memberId] ?? AppImages.defaultAvatar;
                
                return CircleAvatar(
                  radius: 30.r,
                  backgroundImage: ImageUtils.getImageProvider(avatarUrl),
                );
              },
            ),
            
            SizedBox(height: 24.h),

            // Text giới thiệu
            Container(
              padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
              decoration: BoxDecoration(
                color: theme.primaryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.chat_bubble_outline,
                    size: 28.sp,
                    color: theme.primaryColor,
                  ),
                  SizedBox(height: 8.h),
                  Text(
                    'Bắt đầu cuộc trò chuyện',
                    style: TextStyle(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w600,
                      color: theme.primaryColor,
                    ),
                  ),
                  SizedBox(height: 6.h),
                  Text(
                    'Giờ bạn có thể gửi tin nhắn cho mọi người trong nhóm',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12.sp,
                      color: Colors.grey[700],
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    // Chat 1-1: hiển thị avatar, nút kết bạn và text giới thiệu
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 16.h),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Avatar
          CircleAvatar(
            radius: 50.r,
            backgroundImage: ImageUtils.getImageProvider(
              widget.otherUserAvatar ?? AppImages.defaultAvatar,
            ),
          ),
          SizedBox(height: 16.h),
          
          // Tên người dùng
          Text(
            widget.otherUserName,
            style: TextStyle(
              fontSize: 20.sp,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          SizedBox(height: 16.h),

          // Text giới thiệu
          Container(
            padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 12.h),
            decoration: BoxDecoration(
              color: theme.primaryColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12.r),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.chat_bubble_outline,
                  size: 28.sp,
                  color: theme.primaryColor,
                ),
                SizedBox(height: 8.h),
                Text(
                  'Bắt đầu cuộc trò chuyện',
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w600,
                    color: theme.primaryColor,
                  ),
                ),
                SizedBox(height: 6.h),
                Text(
                  'Gửi tin nhắn đầu tiên để bắt đầu trò chuyện với ${widget.otherUserName}',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.sp,
                    color: Colors.grey[700],
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 16.h),

          // 2 nút cùng hàng: Kết bạn và Xem trang cá nhân
          Row(
                children: [
                  // Nút kết bạn (nếu chưa là bạn bè)
                  if (friendStatus != FriendStatus.friend)
                    Expanded(
                      child: Consumer<SocialConnectionViewModel>(
                        builder: (context, socialVm, _) {
                          final status = _getFriendStatus();
                          String buttonText;
                          Color buttonColor;
                          IconData buttonIcon;
                          VoidCallback? onPressed;

                          switch (status) {
                            case FriendStatus.notFriend:
                              buttonText = 'Kết bạn';
                              buttonColor = theme.primaryColor;
                              buttonIcon = Icons.person_add;
                              onPressed = _isLoadingFriendAction
                                  ? null
                                  : () => _handleFriendAction(FriendStatus.notFriend);
                              break;
                            case FriendStatus.requestSent:
                              buttonText = 'Đã gửi';
                              buttonColor = Colors.grey;
                              buttonIcon = Icons.person_add_alt_1;
                              onPressed = _isLoadingFriendAction
                                  ? null
                                  : () => _handleFriendAction(FriendStatus.requestSent);
                              break;
                            case FriendStatus.requestReceived:
                              buttonText = 'Chấp nhận';
                              buttonColor = Colors.green;
                              buttonIcon = Icons.check_circle;
                              onPressed = _isLoadingFriendAction
                                  ? null
                                  : () => _handleFriendAction(FriendStatus.requestReceived);
                              break;
                            case FriendStatus.friend:
                              buttonText = '';
                              buttonColor = Colors.transparent;
                              buttonIcon = Icons.check;
                              onPressed = null;
                              break;
                          }

                          return Container(
                            height: 40.h,
                            margin: EdgeInsets.only(right: 8.w),
                            decoration: BoxDecoration(
                              color: buttonColor,
                              borderRadius: BorderRadius.circular(10.r),
                            ),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: onPressed,
                                borderRadius: BorderRadius.circular(10.r),
                                child: Center(
                                  child: _isLoadingFriendAction
                                      ? SizedBox(
                                          width: 18.w,
                                          height: 18.w,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            valueColor: AlwaysStoppedAnimation<Color>(
                                              Colors.white,
                                            ),
                                          ),
                                        )
                                      : Row(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Icon(
                                              buttonIcon,
                                              color: Colors.white,
                                              size: 16.sp,
                                            ),
                                            SizedBox(width: 6.w),
                                            Flexible(
                                              child: Text(
                                                buttonText,
                                                style: TextStyle(
                                                  fontSize: 13.sp,
                                                  fontWeight: FontWeight.w600,
                                                  color: Colors.white,
                                                ),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          ],
                                        ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  
                  // Nút xem trang cá nhân (luôn hiển thị)
                  Expanded(
                    child: Container(
                      height: 40.h,
                      margin: EdgeInsets.only(left: friendStatus != FriendStatus.friend ? 0 : 0),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10.r),
                        border: Border.all(
                          color: theme.primaryColor,
                          width: 1.5,
                        ),
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () => _onOpenProfile(widget.otherUserId),
                          borderRadius: BorderRadius.circular(10.r),
                          child: Center(
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.person_outline,
                                  color: theme.primaryColor,
                                  size: 16.sp,
                                ),
                                SizedBox(width: 6.w),
                                Flexible(
                                  child: Text(
                                    'Xem trang cá nhân',
                                    style: TextStyle(
                                      fontSize: 13.sp,
                                      fontWeight: FontWeight.w600,
                                      color: theme.primaryColor,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
   final messages = context.watch<MessageViewModel>().getMessages(widget.conversationId);
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: UnfocusWidget(
          child: Column(
            children: [
              /// HEADER
              Container(
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => context.pop(),
                      child: Icon(getAdaptiveBackIcon(context), size: 24.sp),
                    ),
                    SizedBox(width: 16.w,),
                    GestureDetector(
                      onTap: () => _onOpenProfile(widget.otherUserId),
                      child: CircleAvatar(
                        backgroundImage: ImageUtils.getImageProvider(widget.otherUserAvatar ?? AppImages.defaultAvatar),
                        radius: 20.r,
                      ),
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => _onOpenProfile(widget.otherUserId),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.otherUserName,
                              style: TextStyle(
                                fontSize: 16.sp,
                                fontWeight: FontWeight.bold)
                              ),
                            Text(
                              "Hiện đang hoạt động",
                              style: TextStyle(fontSize: 12.sp, color: Colors.grey)),
                          ],
                        ),
                      ),
                    ),
                    Consumer<ConversationViewModel>(
                      builder: (context, convVm, _) {
                        final isGroupChat = _isGroupChat();
                        
                        return PopupMenuButton<String>(
                          icon: Icon(Icons.more_horiz, size: 24.sp),
                          onSelected: (value) {
                            switch (value) {
                              case 'reload':
                                _fetchMessages();
                                break;
                              case 'view_members':
                                _onViewGroupMembers();
                                break;
                              case 'create_group':
                                _onCreateGroupChat();
                                break;
                              case 'delete':
                                _onDeleteConversation();
                                break;
                            }
                          },
                          itemBuilder: (context) => [
                            PopupMenuItem(
                              value: 'reload',
                              child: Row(
                                children: [
                                  Icon(Icons.refresh, size: 20.sp, color: Colors.blue),
                                  SizedBox(width: 8.w),
                                  Text('Tải lại'),
                                ],
                              ),
                            ),
                            if (isGroupChat)
                              PopupMenuItem(
                                value: 'view_members',
                                child: Row(
                                  children: [
                                    Icon(Icons.people, size: 20.sp, color: Colors.blue),
                                    SizedBox(width: 8.w),
                                    Text('Xem danh sách thành viên'),
                                  ],
                                ),
                              )
                            else
                              PopupMenuItem(
                                value: 'create_group',
                                child: Row(
                                  children: [
                                    Icon(Icons.group_add, size: 20.sp, color: Colors.blue),
                                    SizedBox(width: 8.w),
                                    Text('Tạo nhóm chat'),
                                  ],
                                ),
                              ),
                            PopupMenuItem(
                              value: 'delete',
                              child: Row(
                                children: [
                                  Icon(Icons.delete_forever, size: 20.sp, color: Colors.red),
                                  SizedBox(width: 8.w),
                                  Text('Xóa cuộc trò chuyện'),
                                ],
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
              Divider(height: 1.h),

              /// PINNED MESSAGES
              if (_pinnedMessages.isNotEmpty)
                Container(
                  color: Colors.yellow.shade100,
                  padding:
                      EdgeInsets.symmetric(horizontal: 8.w, vertical: 6.h),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GestureDetector(
                        onTap: () {
                          setState(() {
                            _isPinnedExpanded = !_isPinnedExpanded;
                          });
                        },
                        child: Row(
                          children: [
                            const Icon(Icons.push_pin, color: Colors.orange),
                            SizedBox(width: 6.w),
                            Text(
                              "Tin nhắn đã ghim (${_pinnedMessages.length})",
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13.sp,
                              ),
                            ),
                            const Spacer(),
                            Icon(
                              _isPinnedExpanded
                                  ? Icons.expand_less
                                  : Icons.expand_more,
                              size: 20.sp,
                            ),
                          ],
                        ),
                      ),
                      if (_isPinnedExpanded)
                        ..._pinnedMessages.map((msg) => Padding(
                              padding: EdgeInsets.only(left: 28.w, top: 4.h),
                              child: Text(
                                "📌 ${msg.content}",
                                style: TextStyle(
                                  fontStyle: FontStyle.italic,
                                  fontSize: 13.sp,
                                ),
                              ),
                            )),
                    ],
                  ),
                ),

              /// CHAT CONTENT
              /// Luôn hiển thị _buildEmptyState ở đầu danh sách, sau đó là các tin nhắn
              /// Cả hai đều cuộn cùng nhau trong ListView.builder
              Expanded(
                child: ListView.builder(
                  controller: _scrollController,
                  padding: EdgeInsets.only(
                    top: 12.w,
                    bottom: 12.w,
                    left: 12.w,
                    right: 12.w,
                  ),
                  // Luôn có 1 item cho empty state + số lượng tin nhắn
                  // Khi chưa có tin nhắn: itemCount = 1 (chỉ empty state)
                  // Khi có tin nhắn: itemCount = messages.length + 1 (empty state + tin nhắn)
                  itemCount: messages.length + 1,
                  itemBuilder: (context, index) {
                    // Item đầu tiên (index 0) luôn là empty state (text giới thiệu)
                    // Empty state này luôn hiển thị, kể cả khi đã có tin nhắn
                    if (index == 0) {
                      return _buildEmptyState(theme);
                    }
                    
                    // Các item còn lại (index > 0) là danh sách tin nhắn
                    // msgIndex = index - 1 vì đã có empty state ở index 0
                    final msgIndex = index - 1;
                    
                    // Kiểm tra bounds để tránh lỗi
                    if (msgIndex < 0 || msgIndex >= messages.length) {
                      return const SizedBox.shrink();
                    }
                    
                    final msg = messages[msgIndex];
                    final isMe = msg.idSender.trim() == widget.idUser.trim();

                    // Ẩn tin nhắn đang được chỉnh sửa
                    if (_editingMsgIndex == msgIndex) return Container();

                    final idUser = isMe ? widget.idUser : widget.otherUserId;
                    final avatarUrl = isMe
                        ? widget.currentUserAvatar ?? AppImages.defaultAvatar
                        : widget.otherUserAvatar ?? AppImages.defaultAvatar;

                    final showDetails = _selectedMsgIndex == msgIndex;

                    return ChatMessageItem(
                      msg: msg,
                      isMe: isMe,
                      idUser: idUser,
                      avatarUrl: avatarUrl,
                      showDetails: showDetails,
                      onLongPress: () => _showMessageOptions(context, msg),
                      onTap: () {
                        setState(() {
                          _selectedMsgIndex =
                              _selectedMsgIndex == msgIndex ? null : msgIndex;
                        });

                        if (!isMe && !msg.isRead) {
                          msgVm.markMessagesAsRead(
                            conversationId: widget.conversationId,
                            readerId: widget.idUser,
                          );
                        }
                      },
                      onOpenProfile: () => _onOpenProfile(idUser),
                    );
                  },
                ),
              ),

              /// HIỂN THỊ FILE / ẢNH ĐÃ CHỌN
              if (_pickedImage != null || _pickedFile != null)
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                  child: Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12.r),
                        child: GestureDetector(
                          onTap: () {
                            if (_pickedImage != null) {
                              DialogUtils.showImageViewer(
                                context,
                                [_pickedImage!.path], 
                                0,
                                canDelete: false,
                              );
                            }
                          },
                          child: _pickedImage != null
                              ? Image.file(
                                  _pickedImage!,
                                  width: 120.w,
                                  height: 120.w,
                                  fit: BoxFit.cover,
                                )
                              : Container(
                                  width: 200.w,
                                  height: 120.w,
                                  color: Colors.grey.shade200,
                                  alignment: Alignment.center,
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.insert_drive_file, size: 40.sp, color: Colors.grey),
                                      SizedBox(height: 4.h),
                                      Text(
                                        _pickedFile!.path.split("/").last,
                                        textAlign: TextAlign.center,
                                        style: TextStyle(fontSize: 12.sp, color: Colors.black87),
                                      ),
                                    ],
                                  ),
                                ),
                        ),
                      ),
                      Positioned(
                        top: 4,
                        right: 4,
                        child: GestureDetector(
                          onTap: () => setState(() {
                            _pickedImage = null;
                            _pickedFile = null;
                          }),
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.black54,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.close, size: 18, color: Colors.white),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 6.h),
                color: Colors.white,
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => _onPickImage(ImageSource.gallery),
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 12.w),
                        child: Icon(Icons.image,color: theme.primaryColor, size: 24.sp),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => _onPickImage(ImageSource.camera),
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 12.w),
                        child: Icon(Icons.camera_alt,
                        color: theme.primaryColor, size: 24.sp),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => _onPickFile(),
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 12.w),
                        child: Icon(Icons.file_copy,
                        color: theme.primaryColor, size: 24.sp),
                      ),
                    ),
                    Expanded(
                      child: CustomInputField(
                        borderRadius: 40.r,
                        controller: _inputController,
                        keyboardType: TextInputType.text,
                        hintText: 'Viết tin nhắn...',
                        suffixIcon: GestureDetector(
                          onTap: _showIconPicker,
                          child: Icon(Icons.sentiment_satisfied_alt, size: 22.sp, color: Colors.grey),
                        ),
                        contentPadding: EdgeInsets.all(16.w),
                      ),
                    ),
                    GestureDetector(
                      onTap: _onSendMessage,
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 12.w),
                        child: Icon(Icons.send, color: theme.primaryColor, size: 24.sp),
                      ),
                    ),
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
