import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:job_connect/config/constant/app_images.dart';
import 'package:job_connect/config/utils/dialog_utils.dart';
import 'package:job_connect/config/widgets/custom_search_bar.dart';
import 'package:job_connect/config/widgets/not_logged_in_view.dart';
import 'package:job_connect/config/widgets/unfocus_widget.dart';
import 'package:job_connect/features/mini_social/model/conversation_model.dart';
import 'package:job_connect/features/mini_social/view_model/social_connection_view_model.dart';
import 'package:job_connect/features/mini_social/widgets/social_messenger/avatar_messenger_item.dart';
import 'package:job_connect/features/mini_social/widgets/social_messenger/messenger_item.dart';
import 'package:job_connect/features/mini_social/widgets/shimmer/social_conversation_shimmer.dart';
import 'package:provider/provider.dart';
import 'package:job_connect/features/mini_social/view_model/conversation_view_model.dart';
import 'package:job_connect/features/mini_social/view_model/message_view_model.dart';
import 'package:job_connect/features/profile/view_model/user_view_model.dart';
import 'package:job_connect/features/mini_social/model/message_model.dart';
import 'package:job_connect/features/chat/screens/ai_chat_screen.dart';

class SocialMessengerScreen extends StatefulWidget {
  final bool isLoggedIn;
  final String idUser;

  const SocialMessengerScreen({
    super.key,
    required this.isLoggedIn,
    required this.idUser,
  });

  @override
  State<SocialMessengerScreen> createState() => _SocialMessengerScreenState();
}

class _SocialMessengerScreenState extends State<SocialMessengerScreen> with AutomaticKeepAliveClientMixin {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocus = FocusNode();

  bool _isInitialized = false;
  bool _isLoading = false;

  int _selectedTab = 0;
  final List<String> _tabs = ["Tin nhắn", "Chưa đọc", "Tin nhắn chờ", "Nhóm của bạn"];
  String _searchKeyword = '';


  late ConversationViewModel conversationVm;
  late MessageViewModel msgVm;
  late UserViewModel userVm;
  late SocialConnectionViewModel socialConnectionVm;

  @override
  void initState() {
    super.initState();
    userVm = context.read<UserViewModel>();
    conversationVm = context.read<ConversationViewModel>();
    msgVm = context.read<MessageViewModel>();
    socialConnectionVm = context.read<SocialConnectionViewModel>();

    // Listener cho search
    _searchController.addListener(() {
      setState(() {
        _searchKeyword = _searchController.text.trim().toLowerCase();
      });
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initDataOnce();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  Future<void> _initDataOnce() async {
    if (_isInitialized) return;
    if (!mounted) return;
    
    setState(() => _isLoading = true);
    
    try {
      await _initData();
      if (mounted) {
        setState(() {
          _isInitialized = true;
          _isLoading = false;
        });
      }
    } catch (e) {
      // Handle error - đảm bảo loading được reset
      if (mounted) {
        setState(() {
          _isLoading = false;
          // Vẫn set initialized để không retry liên tục
          _isInitialized = true;
        });
      }
    }
  }

  Future<void> _initData() async {
    try {
      // Lấy current user trước
      await userVm.getCurrentUser(widget.idUser);
      
      // Kiểm tra nếu không có current user thì dừng
      if (userVm.currentUser == null) {
        return;
      }

      // Fetch conversations
      await conversationVm.fetchConversationsByUser(userId: widget.idUser);
      
      // Fetch danh sách bạn bè
      await socialConnectionVm.getFriends(userId: widget.idUser);

      // Copy list conversations để tránh concurrent modification
      final conversations = List<ConversationModel>.from(conversationVm.conversations);
      
      // Fetch tất cả user còn lại và last message
      for (var convo in conversations) {
        if (!mounted) break;
        
        // Fetch users cho các members
        for (var memberId in convo.members) {
          if (memberId != widget.idUser &&
              !userVm.users.any((u) => u.idUser == memberId)) {
            try {
              final user = await userVm.fetchUserViewerById(memberId);
              if (user != null && mounted) {
                userVm.users.add(user);
              }
            } catch (e) {
              // Bỏ qua lỗi khi fetch user, tiếp tục với user khác
              continue;
            }
          }
        }
        
        // Fetch messages cho conversation
        try {
          await msgVm.fetchMessages(conversationId: convo.idConversation, limit: 50);
        } catch (e) {
          // Bỏ qua lỗi khi fetch messages, tiếp tục với conversation khác
          continue;
        }
      }
    } catch (e) {
      // Re-throw để _initDataOnce có thể handle
      rethrow;
    }
  }

  /// Refresh toàn bộ page - clear dữ liệu cũ và fetch lại (dùng cho nút refresh)
  Future<void> _onRefresh() async {
    if (!mounted) return;
    
    setState(() {
      _isLoading = true;
    });
    
    try {
      // Clear tất cả dữ liệu cũ
      // 1. Clear messages trước (vì có thể reference đến conversations)
      msgVm.clearAllMessages();
      
      // 2. Clear conversations - sẽ được replace khi fetch lại
      // Không cần clear thủ công vì fetchConversationsByUser sẽ replace toàn bộ
      
      // 3. Clear users (giữ lại currentUser để không phải fetch lại)
      final currentUser = userVm.currentUser;
      userVm.users.clear();
      if (currentUser != null) {
        userVm.users.add(currentUser);
      }
      
      // 4. Clear friends - sẽ được replace khi fetch lại
      // Không cần clear thủ công vì getFriends sẽ replace toàn bộ
      
      // 5. Clear search text
      _searchController.clear();
      _searchKeyword = '';
      
      // 6. Reset tab về tab đầu tiên
      _selectedTab = 0;
      
      // 7. Đợi một frame để đảm bảo UI đã cập nhật trước khi fetch lại
      await Future.delayed(const Duration(milliseconds: 100));
      
      // 8. Fetch lại toàn bộ dữ liệu (sẽ tự động notify listeners)
      await _initData();
      
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isInitialized = true;
        });
      }
    } catch (e) {
      // Handle error
      debugPrint('Error refreshing messenger: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  /// Refresh dữ liệu khi kéo xuống (pull-to-refresh) - không reset tab và search
  Future<void> _onPullToRefresh() async {
    if (!mounted) return;
    
    try {
      // Fetch lại conversations
      await conversationVm.fetchConversationsByUser(userId: widget.idUser);
      
      // Fetch lại danh sách bạn bè
      await socialConnectionVm.getFriends(userId: widget.idUser);

      // Copy list conversations để tránh concurrent modification
      final conversations = List<ConversationModel>.from(conversationVm.conversations);
      
      // Fetch tất cả user còn lại và last message
      for (var convo in conversations) {
        if (!mounted) break;
        
        // Fetch users cho các members
        for (var memberId in convo.members) {
          if (memberId != widget.idUser &&
              !userVm.users.any((u) => u.idUser == memberId)) {
            try {
              final user = await userVm.fetchUserViewerById(memberId);
              if (user != null && mounted) {
                userVm.users.add(user);
              }
            } catch (e) {
              // Bỏ qua lỗi khi fetch user, tiếp tục với user khác
              continue;
            }
          }
        }
        
        // Fetch messages cho conversation
        try {
          await msgVm.fetchMessages(conversationId: convo.idConversation, limit: 50);
        } catch (e) {
          // Bỏ qua lỗi khi fetch messages, tiếp tục với conversation khác
          continue;
        }
      }
    } catch (e) {
      // Handle error - không cần hiển thị lỗi vì đây là pull-to-refresh
      debugPrint('Error pull-to-refresh messenger: $e');
    }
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

  void _onAddMembersToGroup(ConversationModel convo) {
    context.push(
      '/social/add-members-to-group-chat',
      extra: {
        'conversationId': convo.idConversation,
        'idUser': widget.idUser,
        'isLoggedIn': widget.isLoggedIn,
      },
    );
  }

  void _onDeleteConversation(ConversationModel convo) {
    DialogUtils.showConfirmationDialog(
      context: context,
      title: "Xóa cuộc trò chuyện",
      message: "Bạn có muốn xóa cuộc trò chuyện này?",
      icon: Icons.delete,
      onConfirm: () async {
        conversationVm.removeConversation(convo.idConversation);
        conversationVm.removeMember(
          conversationId: convo.idConversation,
          userId: widget.idUser,
        );
      },
    );
  }

  ConversationModel? _findConversationWithUser(String otherUserId) {
    try {
      return conversationVm.conversations.firstWhere((c) =>
          c.members.contains(widget.idUser) && c.members.contains(otherUserId));
    } catch (_) {
      return null;
    }
  }

  /// Kiểm tra xem content có phải là post ID (32 ký tự hex) không
  bool _isPostId(String content) {
    return RegExp(r'^[a-f0-9]{32}$').hasMatch(content);
  }


  /// Kiểm tra xem content có chứa HTML tags không
  bool _isHtmlContent(String content) {
    return RegExp(r'<[^>]+>').hasMatch(content);
  }

  /// Kiểm tra xem message có phải là loại đặc biệt không (post ID, group ID, HTML)
  bool _isSpecialMessage(MessageModel msg) {
    if (msg.content.isEmpty) return false;
    return _isPostId(msg.content) || _isHtmlContent(msg.content);
  }

  String formatMessageContent(MessageModel msg, String senderName, String currentUserId, {bool isGroupChat = false}) {
    final isMe = msg.idSender == currentUserId;

    // Nếu là tin nhắn đặc biệt (post ID, group ID, HTML), hiển thị "1 tin nhắn mới"
    if (_isSpecialMessage(msg)) {
      if (isGroupChat) {
        return isMe ? "Bạn: 1 tin nhắn mới" : "$senderName: 1 tin nhắn mới";
      }
      // Chat 1-1: nếu đối phương gửi thì hiển thị tên, nếu mình gửi thì "Bạn:"
      return isMe ? "Bạn: 1 tin nhắn mới" : "$senderName: 1 tin nhắn mới";
    }

    // Nếu không có content hoặc content rỗng, hiển thị "Hãy bắt đầu tin nhắn mới"
    if (msg.content.isEmpty || msg.content == 'Chưa có tin nhắn') {
      return "Hãy bắt đầu tin nhắn mới";
    }

    final content = msg.content;

    if (isGroupChat) {
      // Trong nhóm chat, luôn hiển thị tên người gửi
      return isMe ? "Bạn: $content" : "$senderName: $content";
    }
    // Chat 1-1: nếu đối phương gửi thì hiển thị tên, nếu mình gửi thì "Bạn:"
    return isMe ? "Bạn: $content" : "$senderName: $content";
  }

  bool _isGroupChat(ConversationModel convo) {
    return convo.members.length > 2;
  }

  String _getGroupChatName(ConversationModel convo) {
    // Lấy tên của tất cả members (trừ current user) và ghép lại
    final otherMemberIds = convo.members.where((id) => id != widget.idUser).toList();
    final memberNames = <String>[];
    
    for (var memberId in otherMemberIds) {
      try {
        final user = userVm.users.firstWhere((u) => u.idUser == memberId);
        memberNames.add(user.userName);
      } catch (_) {
        // Nếu chưa load user, dùng ID
        memberNames.add(memberId.substring(0, 8));
      }
    }
    
    if (memberNames.isEmpty) {
      return "Nhóm chat";
    }
    
    // Giới hạn hiển thị tối đa 3 tên, nếu nhiều hơn thì thêm "..."
    if (memberNames.length <= 3) {
      return memberNames.join(", ");
    } else {
      return "${memberNames.take(3).join(", ")} và ${memberNames.length - 3} người khác";
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final currentUser = userVm.currentUser;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        minimum: EdgeInsets.all(widget.isLoggedIn == true ? 16.r : 0),
        child: UnfocusWidget(
          child: _buildBody(currentUser),
        ),
      ),
    );
  }
  
  Widget _buildBody(currentUser) {
     if(widget.isLoggedIn == false){
      return NotLoggedInView(
        title: "Bạn ơi, đăng nhập nào!",
        subtitle: "Hãy đăng nhập để bắt đầu trò chuyện ngay.",
        onLoginPressed: () => context.push("/auth/login"),
      );
    }

    // Hiển thị loading nếu đang load lần đầu hoặc chưa initialized
    if ((_isLoading && !_isInitialized) || !_isInitialized) {
      return Center(child: SocialConversationShimmer(),
      );
    }

    // Hiển thị nội dung chính
    return Column(
      children: [
        // Search bar và nút tạo nhóm
        Row(
          children: [
            Expanded(
              child: CustomSearchBar(
                controller: _searchController,
                focusNode: _searchFocus,
                hintText: 'Tìm kiếm bạn bè',
                borderRadius: 20.r,
              ),
            ),
            SizedBox(width: 12.w),
            GestureDetector(
              onTap: _onCreateGroupChat,
              child: Container(
                width: 48.w,
                height: 48.w,
                decoration: BoxDecoration(
                  color: Colors.blue,
                  borderRadius: BorderRadius.circular(20.r),
                ),
                child: Icon(
                  Icons.group_add,
                  color: Colors.white,
                  size: 24.sp,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: 16.w,),
        // STORY CIRCLE
        if (currentUser != null)
          Consumer<SocialConnectionViewModel>(
            builder: (context, socialVm, child) {
                final friends = socialVm.friends;
                final user = currentUser; // Local variable để tránh warning
                
                return SizedBox(
                  height: 70.h,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: friends.length + 1,
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        return AvatarMessengerItem(
                          name: user.userName,
                          imageUrl: user.avatarUrl ?? AppImages.defaultAvatar,
                          radius: 34.r,
                          onTap: () {
                            context.push(
                              '/social/profile',
                              extra: {'idUser': widget.idUser},
                            );
                          },
                        );
                      }
      
                      final friend = friends[index - 1];
      
                      return AvatarMessengerItem(
                        name: friend.name,
                        imageUrl: friend.avatar,
                        radius: 34.r,
                        onTap: () {
                          final convo = _findConversationWithUser(friend.id);
                          final currentAvatar =
                              user.avatarUrl ?? AppImages.defaultAvatar;
                          context.push(
                            '/social/messenger-detail',
                            extra: {
                              'isLoggedIn': widget.isLoggedIn,
                              'idUser': widget.idUser,
                              'conversationId': convo?.idConversation ?? '',
                              'otherUserName': friend.name,
                              'otherUserId': friend.id,
                              'otherUserAvatar': friend.avatar,
                              'currentUserAvatar': currentAvatar
                            },
                          );
                        },
                      );
                    },
                  ),
                );
              },
          ),
        SizedBox(height: 16.h),
        _buildCustomTabBar(),
        if (currentUser != null)
          Expanded(child: _buildTabBody(currentUser))
        else
          Expanded(
            child: Center(
              child: Text(
                'Không thể tải dữ liệu',
                style: TextStyle(fontSize: 14.sp, color: Colors.grey[600]),
              ),
            ),
          ),
      ],
    );
  }

  /// CUSTOM TABBAR dạng chip bo tròn
  Widget _buildCustomTabBar() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: List.generate(_tabs.length, (index) {
          final isSelected = _selectedTab == index;
          return Padding(
            padding: EdgeInsets.only(right: 8.w),
            child: GestureDetector(
              onTap: () {
                setState(() {
                  _selectedTab = index;
                });
              },
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
                decoration: BoxDecoration(
                  color: isSelected ? Colors.blue : Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(50.r),
                ),
                child: Text(
                  _tabs[index],
                  style: TextStyle(
                    color: isSelected ? Colors.white : Colors.black87,
                    fontWeight: FontWeight.bold,
                    fontSize: 14.sp,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  /// Body theo tab được chọn (Widget thông thường)
  Widget _buildTabBody(currentUser) {
    switch (_selectedTab) {
      case 0: // Tất cả
        return _buildMessagesTab(currentUser, filter: (c, m) => true);
      case 1: // Chưa đọc
        return _buildMessagesTab(currentUser, filter: (c, m) {
          // Chỉ đếm tin nhắn chưa đọc của đối phương (không phải của mình)
          return msgVm.getMessages(c.idConversation).any((msg) =>
              msg.idConversation == c.idConversation &&
              !msg.isRead &&
              msg.idSender != widget.idUser);
        });
      case 2: // Tin nhắn chờ
        return _buildMessagesTab(currentUser, filter: (c, m) {
          // Với nhóm chat, không áp dụng filter "tin nhắn chờ"
          if (_isGroupChat(c)) return false;
          
          // Lấy danh sách tin nhắn trong conversation
          final messages = msgVm.getMessages(c.idConversation)
              .where((msg) => msg.idConversation == c.idConversation)
              .toList();
          
          // Nếu không có tin nhắn nào, không hiển thị
          if (messages.isEmpty) return false;
          
          // Tìm tin nhắn cuối cùng từ người khác (không phải current user)
          final lastMessageFromOther = messages
              .where((msg) => msg.idSender != widget.idUser)
              .fold<MessageModel?>(
                null,
                (prev, msg) {
                  if (prev == null) return msg;
                  return msg.sentAt.isAfter(prev.sentAt) ? msg : prev;
                },
              );
          
          // Nếu không có tin nhắn từ người khác, không hiển thị
          if (lastMessageFromOther == null) return false;
          
          // Kiểm tra xem người gửi tin nhắn đó có phải là bạn bè không
          final senderId = lastMessageFromOther.idSender;
          final isFriend = socialConnectionVm.friends.any((f) => f.id == senderId);
          
          // Chỉ xét tin nhắn từ người chưa kết bạn
          if (isFriend) return false;
          
          // Kiểm tra xem bạn đã trả lời chưa (có tin nhắn nào từ current user sau tin nhắn cuối cùng của người đó không)
          final hasReplied = messages.any((msg) =>
              msg.idSender == widget.idUser &&
              msg.sentAt.isAfter(lastMessageFromOther.sentAt));
          
          // Chỉ hiển thị nếu chưa trả lời (chưa có tin nhắn từ bạn sau tin nhắn của họ)
          return !hasReplied;
        });
      case 3: // Nhóm của bạn
        return _buildMessagesTab(currentUser, filter: (c, m) {
          // Chỉ hiển thị group chats (nhiều hơn 2 members)
          return _isGroupChat(c);
        });
      default:
        return Container();
    }
  }

  /// TAB: Danh sách Messenger với filter
  Widget _buildMessagesTab(currentUser, {required bool Function(ConversationModel convo, List<MessageModel> messages) filter}) {
    final fixedMessage = MessageModel(
      idMessage: "ai_chat",
      idConversation: "ai_chat",
      idSender: "ai_bot",
      content: "Hãy tâm sự về công việc với AI...",
      messageType: "text",
      sentAt: DateTime.now(),
      isRead: true,
    );
    final conversationVm = context.watch<ConversationViewModel>();
    final filteredConvos = conversationVm.conversations
      .where((c) => filter(c, msgVm.getMessages(c.idConversation)))
      .where((c) {
        if (_searchKeyword.isEmpty) return true;
        // Tìm kiếm theo tên người dùng trong cuộc hội thoại
        if (_isGroupChat(c)) {
          // Tìm kiếm trong nhóm chat: tìm trong tên nhóm hoặc tên các thành viên
          final groupName = _getGroupChatName(c);
          if (groupName.toLowerCase().contains(_searchKeyword)) return true;
          
          // Tìm trong tên các thành viên
          for (var memberId in c.members) {
            if (memberId == widget.idUser) continue;
            try {
              final user = userVm.users.firstWhere((u) => u.idUser == memberId);
              if (user.userName.toLowerCase().contains(_searchKeyword)) return true;
            } catch (_) {}
          }
          return false;
        } else {
          // Chat 1-1: tìm theo tên người dùng
          try {
            final otherUser = userVm.users.firstWhere(
              (u) => c.members.contains(u.idUser) && u.idUser != widget.idUser,
            );
            return otherUser.userName.toLowerCase().contains(_searchKeyword);
          } catch (_) {
            return false;
          }
        }
      })
      .toList();

    return RefreshIndicator(
      onRefresh: _onPullToRefresh,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        itemCount: 1 + filteredConvos.length,
        itemBuilder: (context, index) {
                if (index == 0) {
                  return MessengerItem(
                    msg: fixedMessage,
                    name: "Chat với AI",
                    avatarUrl: AppImages.ai,
                    isAi: true,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => AIChatScreen(
                        isLoggedIn: widget.isLoggedIn,
                        idUser: widget.idUser,
                      )),
                    ),
                  );
                }

                final convo = filteredConvos[index - 1];
                final isGroup = _isGroupChat(convo);

                // Lấy tin nhắn cuối cùng (loại bỏ các tin nhắn đã thu hồi)
                final lastMsg = msgVm.getMessages(convo.idConversation)
                    .where((m) => 
                        m.idConversation == convo.idConversation &&
                        !m.isRecalled) // Loại bỏ tin nhắn đã thu hồi
                    .fold<MessageModel?>(null, (prev, m) {
                  if (prev == null) return m;
                  return m.sentAt.isAfter(prev.sentAt) ? m : prev;
                });

                // Chỉ đếm tin nhắn chưa đọc của đối phương (không phải của mình)
                final unreadCount = msgVm.getMessages(convo.idConversation).where((m) =>
                    m.idConversation == convo.idConversation &&
                    !m.isRead &&
                    m.idSender != widget.idUser).length;

                if (isGroup) {
                  // Xử lý nhóm chat
                  final groupName = _getGroupChatName(convo);
                  String? senderName;
                  
                  if (lastMsg != null && lastMsg.idSender != widget.idUser) {
                    try {
                      final sender = userVm.users.firstWhere((u) => u.idUser == lastMsg.idSender);
                      senderName = sender.userName;
                    } catch (_) {
                      // Nếu chưa load được user, dùng ID ngắn
                      senderName = lastMsg.idSender.length > 8 
                          ? lastMsg.idSender.substring(0, 8) 
                          : lastMsg.idSender;
                    }
                  }

                  final lastMsgDisplay = lastMsg ?? MessageModel(
                    idMessage: '',
                    idConversation: convo.idConversation,
                    idSender: convo.members.firstWhere((id) => id != widget.idUser, orElse: () => widget.idUser),
                    content: '',
                    messageType: 'text',
                    sentAt: DateTime.now(),
                    isRead: true,
                  );

                  final displayText = formatMessageContent(
                    lastMsgDisplay,
                    senderName ?? "Người dùng",
                    widget.idUser,
                    isGroupChat: true,
                  );

                  return MessengerItem(
                    key: ValueKey(convo.idConversation),
                    msg: MessageModel(
                      idMessage: lastMsgDisplay.idMessage,
                      idConversation: convo.idConversation,
                      idSender: lastMsgDisplay.idSender,
                      content: displayText,
                      messageType: lastMsgDisplay.messageType,
                      sentAt: lastMsgDisplay.sentAt,
                      isRead: lastMsgDisplay.isRead,
                      fileUrl: lastMsgDisplay.fileUrl,
                      fileName: lastMsgDisplay.fileName,
                      fileSize: lastMsgDisplay.fileSize,
                    ),
                    unreadCount: unreadCount,
                    name: groupName,
                    avatarUrl: AppImages.logoApp, // Logo app cho nhóm chat
                    isGroupChat: true,
                    onDelete: () => _onDeleteConversation(convo),
                    onAddMembers: () => _onAddMembersToGroup(convo),
                    onTap: () {
                      final currentAvatar = currentUser.avatarUrl ?? AppImages.defaultAvatar;
                      // Với nhóm chat, dùng member đầu tiên làm otherUserId (hoặc có thể tạo groupName)
                      final firstOtherMember = convo.members.firstWhere(
                        (id) => id != widget.idUser,
                        orElse: () => convo.members.first,
                      );
                      
                      context.push(
                        '/social/messenger-detail',
                        extra: {
                          'isLoggedIn': widget.isLoggedIn,
                          'idUser': widget.idUser,
                          'conversationId': convo.idConversation,
                          'otherUserName': groupName,
                          'otherUserId': firstOtherMember,
                          'otherUserAvatar': AppImages.logoApp,
                          'currentUserAvatar': currentAvatar,
                        },
                      );
                    },
                  );
                } else {
                  // Xử lý chat 1-1
                  final otherUser = userVm.users.firstWhere(
                    (u) =>
                        convo.members.contains(u.idUser) &&
                        u.idUser != widget.idUser,
                    orElse: () => currentUser,
                  );

                  final lastMsgDisplay = lastMsg ?? MessageModel(
                    idMessage: '',
                    idConversation: convo.idConversation,
                    idSender: otherUser.idUser,
                    content: '',
                    messageType: 'text',
                    sentAt: DateTime.now(),
                    isRead: true,
                  );

                  final displayText = formatMessageContent(
                    lastMsgDisplay,
                    otherUser.userName,
                    widget.idUser,
                  );

                  return MessengerItem(
                    key: ValueKey(convo.idConversation),
                    msg: MessageModel(
                      idMessage: lastMsgDisplay.idMessage,
                      idConversation: convo.idConversation,
                      idSender: lastMsgDisplay.idSender.isNotEmpty
                          ? lastMsgDisplay.idSender
                          : otherUser.idUser,
                      content: displayText,
                      messageType: lastMsgDisplay.messageType,
                      sentAt: lastMsgDisplay.sentAt,
                      isRead: lastMsgDisplay.isRead,
                      fileUrl: lastMsgDisplay.fileUrl,
                      fileName: lastMsgDisplay.fileName,
                      fileSize: lastMsgDisplay.fileSize,
                    ),
                    unreadCount: unreadCount,
                    name: otherUser.userName,
                    avatarUrl: otherUser.avatarUrl ?? "",
                    onDelete: () => _onDeleteConversation(convo),
                    onTap: () {
                      final currentAvatar = currentUser.avatarUrl ?? AppImages.defaultAvatar;
                      context.push(
                        '/social/messenger-detail',
                        extra: {
                          'isLoggedIn': widget.isLoggedIn,
                          'idUser': widget.idUser,
                          'conversationId': convo.idConversation,
                          'otherUserName': otherUser.userName,
                          'otherUserId': otherUser.idUser,
                          'otherUserAvatar':
                              otherUser.avatarUrl ?? AppImages.defaultAvatar,
                          'currentUserAvatar': currentAvatar,
                        },
                      );
                    },
                  );
                }
              },
            ),
    );
  }

  @override
  bool get wantKeepAlive => true;
}
