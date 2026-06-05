import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:job_connect/config/constant/app_strings.dart';
import 'package:job_connect/config/enum/user_role.dart';
import 'package:job_connect/config/widgets/custom_app_bar_title_large.dart';
import 'package:job_connect/features/chat/widgets/ai_chat_input_field.dart';
import 'package:job_connect/features/chat/widgets/ai_chat_message.dart';
import 'package:job_connect/features/profile/view_model/user_view_model.dart';

typedef RefreshCallback = Future<void> Function();

class AIChatScreen extends StatefulWidget {
  final bool isLoggedIn;
  final String idUser;

  const AIChatScreen({
    super.key,
    required this.isLoggedIn,
    required this.idUser,
  });

  @override
  State<AIChatScreen> createState() => _AIChatScreenState();
}

class _AIChatScreenState extends State<AIChatScreen>
    with TickerProviderStateMixin {
  final TextEditingController _messageController = TextEditingController();
  final List<AiChatMessage> _messages = [];
  final ScrollController _scrollController = ScrollController();
  late AnimationController _typingAnimationController;

  bool _isTyping = false;
  bool _isLoadingScreen = true;

  final String _apiGroqKey = dotenv.env['CHATBOT_API_KEY'] ?? '';

  static const String _endpoint = 'https://api.groq.com/openai/v1/chat/completions';
  static const String _model = 'llama-3.1-8b-instant';

  late UserViewModel _userVm;

  String? get _currentRole => _userVm.roleName;
  bool get _isRecruiter => _currentRole == UserRole.recruiter.name;

  @override
  void initState() {
    super.initState();
    _userVm = context.read<UserViewModel>();
    if (_userVm.roleName == null) {
      _userVm.loadRoleName();
    }

    _typingAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..repeat(reverse: true);

    _initializeChat();
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    _typingAnimationController.dispose();
    super.dispose();
  }

  void _initializeChat() {
    setState(() {
      _isLoadingScreen = true;
      _messages.clear();
    });

    _addBotMessage(
      _getWelcomeMessage(),
      hasOptions: true,
      options: _getInitialOptions(),
    );

    setState(() => _isLoadingScreen = false);
  }

  String _getSystemPrompt() {
    if (_isRecruiter) {
      return 'Bạn là trợ lý AI hỗ trợ nhà tuyển dụng của ${AppStrings.appName}. Trả lời ngắn gọn, chuyên nghiệp, đúng trọng tâm.';
    }
    return 'Bạn là trợ lý AI tư vấn nghề nghiệp IT, Design, Marketing của ${AppStrings.appName}. Trả lời ngắn gọn, đúng trọng tâm.';
  }

  String _getWelcomeMessage() {
    return _isRecruiter
        ? 'Xin chào! Tôi có thể hỗ trợ tuyển dụng cho bạn.'
        : 'Xin chào! Tôi có thể tư vấn nghề nghiệp cho bạn.';
  }

  List<String> _getInitialOptions() {
    print('isRecruiter: $_isRecruiter');
    return _isRecruiter
      ? [
          // ===== NHÀ TUYỂN DỤNG =====
          'Viết mô tả công việc',
          'Đánh giá CV ứng viên',
          'Tìm ứng viên phù hợp',
          'Lọc CV nhanh theo yêu cầu',
          'Gợi ý câu hỏi phỏng vấn',
          'Đánh giá kỹ năng ứng viên',
          'Xây dựng quy trình tuyển dụng',
          'So sánh các ứng viên',
          'Tư vấn mức lương phù hợp',
          'Cách thu hút ứng viên tốt',
        ]
      : [
          // ===== NGƯỜI TÌM VIỆC =====
          'Định hướng nghề nghiệp',
          'Muốn đi làm thì bắt đầu từ đâu',
          'Cần học kỹ năng gì để xin việc',
          'Cách viết CV cho người mới',
          'Review CV của tôi',
          'Chuẩn bị phỏng vấn xin việc',
          'Lương người mới ra trường',
          'Chưa có kinh nghiệm nên làm gì',
          'Học bao lâu thì đi làm được',
          'Gợi ý công việc phù hợp với tôi',
        ];
  }

  Color _getPrimaryColor(ThemeData theme) {
    return _isRecruiter ? const Color(0xFF1A237E) : theme.primaryColor;
  }

  void _addBotMessage(
    String message, {
    bool hasOptions = false,
    List<String> options = const [],
  }) {
    setState(() {
      _messages.add(AiChatMessage(
        message: message,
        isUser: false,
        hasOptions: hasOptions,
        options: options,
        onOptionTap: _handleOptionTap,
      ));
    });
    _scrollToBottom();
  }

  void _addUserMessage(String text, {bool isOption = false}) {
    setState(() {
      _messages.add(AiChatMessage(
        message: text,
        isUser: true,
        isOptionMessage: isOption,
      ));
    });
    _scrollToBottom();
  }

  void _handleOptionTap(String option) {
    _addUserMessage(option, isOption: true);
    _processMessageForAI(option);
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 150), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _processMessageForAI(String text) async {
    if (_apiGroqKey.isEmpty) {
      _addBotMessage('Chưa cấu hình API Key.');
      return;
    }
    setState(() => _isTyping = true);
    await _sendMessageToChatBot(text);
    setState(() => _isTyping = false);
  }

  Future<void> _sendMessageToChatBot(String message) async {
    try {
      final response = await http.post(
        Uri.parse(_endpoint),
        headers: {
          'Authorization': 'Bearer $_apiGroqKey',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'model': _model,
          'messages': [
            {'role': 'system', 'content': _getSystemPrompt()},
            ..._messages.map((m) => {
                  'role': m.isUser ? 'user' : 'assistant',
                  'content': m.message,
                }),
            {'role': 'user', 'content': message},
          ],
          'temperature': 0.7,
          'max_tokens': 500,
        }),
      );

      if (response.statusCode != 200) {
        throw Exception(response.body);
      }

      final data = jsonDecode(response.body);
      final aiText =
          data['choices'][0]['message']['content']?.toString() ?? '';

      _addBotMessage(aiText);
    } catch (e) {
      debugPrint('Error: $e');
      _addBotMessage('AI ${AppStrings.appName} đang bận, vui lòng thử lại.');
    }
  }

  void _handleSubmitted(String text) {
    final msg = text.trim();
    if (msg.isEmpty) return;
    _messageController.clear();
    FocusScope.of(context).unfocus();
    _addUserMessage(msg);
    _processMessageForAI(msg);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primaryColor = _getPrimaryColor(theme);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: CustomAppbarTitleLarge(
        backgroundColor: primaryColor.withValues(alpha: 0.8),
        title: 'AI tư vấn ${AppStrings.appName}',
        textColor: Colors.white,
        iconColor: Colors.white,
        onBack: () => context.pop(),
        actions: [
          IconButton(
            icon: Icon(Icons.refresh_rounded,
                color: Colors.white, size: 24.sp),
            onPressed: _initializeChat,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _isLoadingScreen
                ? Center(
                    child: SpinKitRipple(
                      color: primaryColor,
                      size: 60.sp,
                    ),
                  )
                : ListView.builder(
                    controller: _scrollController,
                    padding:
                        EdgeInsets.symmetric(horizontal: 12.w, vertical: 16.h),
                    itemCount: _messages.length,
                    itemBuilder: (context, index) {
                      final message = _messages[index];
                      return AnimationConfiguration.staggeredList(
                        position: index,
                        duration: const Duration(milliseconds: 300),
                        child: FadeInAnimation(
                          child: AiChatMessage(
                            message: message.message,
                            isUser: message.isUser,
                            hasOptions: message.hasOptions,
                            options: message.options,
                            onOptionTap: message.onOptionTap,
                            isOptionMessage: message.isOptionMessage,
                            primaryColor: primaryColor,
                          ),
                        ),
                      );
                    },
                  ),
          ),
          if (_isTyping)
            Padding(
              padding: EdgeInsets.all(12.w),
              child: SpinKitThreeBounce(
                color: primaryColor,
                size: 18.sp,
              ),
            ),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
            color: theme.cardColor,
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    child: AIChatInputField(
                      controller: _messageController,
                      theme: theme,
                      primaryColor: primaryColor,
                      onSubmitted: _handleSubmitted,
                    ),
                  ),
                  SizedBox(width: 8.w),
                  Material(
                    color: primaryColor,
                    shape: const CircleBorder(),
                    child: InkWell(
                      onTap: () =>
                          _handleSubmitted(_messageController.text),
                      child: Padding(
                        padding: EdgeInsets.all(14.w),
                        child: Icon(Icons.send_rounded,
                            color: Colors.white, size: 24.sp),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
