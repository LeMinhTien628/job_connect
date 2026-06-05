import 'package:flutter/material.dart';
import 'package:job_connect/features/mini_social/model/conversation_model.dart';
import 'package:job_connect/features/mini_social/service/conversation_service.dart';

class ConversationViewModel extends ChangeNotifier {
  final ConversationService _conversationService = ConversationService();

  // STATE
  bool _isLoading = false;
  String? _errorMessage;
  List<ConversationModel> _conversations = [];

  // GETTERS
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  List<ConversationModel> get conversations => _conversations;

  // PRIVATE SET STATE
  void _setState({
    bool? isLoading,
    String? errorMessage,
    List<ConversationModel>? conversations,
  }) {
    _isLoading = isLoading ?? _isLoading;
    _errorMessage = errorMessage;
    if (conversations != null) _conversations = conversations;
    notifyListeners();
  }

  // PRIVATE WRAPPER API CALL
  Future<void> _handleApiCall<T>({
    required Future<T> Function() apiCall,
    void Function(T)? onSuccess,
  }) async {
    _setState(isLoading: true, errorMessage: null);
    try {
      final result = await apiCall();
      if (onSuccess != null) onSuccess(result);
      _setState(isLoading: false);
    } catch (e) {
      _setState(isLoading: false, errorMessage: e.toString());
    }
  }

  // FETCH CONVERSATIONS BY USER
  Future<void> fetchConversationsByUser({required String userId}) async {
    await _handleApiCall(
      apiCall: () => _conversationService.getConversationsByUser(userId: userId),
      onSuccess: (List<ConversationModel> list) {
        _setState(conversations: list);
      },
    );
  }

  // CREATE CONVERSATION (nếu chưa tồn tại)
  Future<ConversationModel?> createConversation({required List<String> memberIds}) async {
    // Đảm bảo danh sách conversations đã được load
    if (_conversations.isEmpty) {
      final currentUserId = memberIds.isNotEmpty ? memberIds.first : null;
      if (currentUserId != null) {
        await fetchConversationsByUser(userId: currentUserId);
      }
    }

    // Kiểm tra xem conversation đã tồn tại chưa (chỉ cho 1-1 conversation)
    if (memberIds.length == 2) {
      ConversationModel? existing;
      for (var c in _conversations) {
        // Kiểm tra nếu là cuộc hội thoại 1-1 với cùng 2 thành viên
        if (c.members.length == 2 &&
            c.members.toSet().containsAll(memberIds) &&
            memberIds.toSet().containsAll(c.members)) {
          existing = c;
          break;
        }
      }

      if (existing != null) return existing;
    } else {
      // Với group chat, kiểm tra xem có conversation nào có cùng tất cả members không
      ConversationModel? existing;
      for (var c in _conversations) {
        if (c.members.length == memberIds.length &&
            c.members.toSet().containsAll(memberIds) &&
            memberIds.toSet().containsAll(c.members)) {
          existing = c;
          break;
        }
      }

      if (existing != null) return existing;
    }

    ConversationModel? createdConvo;
    await _handleApiCall(
      apiCall: () => _conversationService.createConversation(memberIds: memberIds),
      onSuccess: (ConversationModel convo) {
        // Kiểm tra lại trước khi thêm để tránh duplicate
        final alreadyExists = _conversations.any((c) => 
          c.idConversation == convo.idConversation ||
          (c.members.length == convo.members.length &&
           c.members.toSet().containsAll(convo.members) &&
           convo.members.toSet().containsAll(c.members))
        );
        
        if (!alreadyExists) {
          // Thêm vào đầu danh sách
          _setState(conversations: [convo, ..._conversations]);
        }
        createdConvo = convo;
      },
    );

    return createdConvo;
  }

  // ADD MEMBER
  Future<void> addMembers({required String conversationId, required String userIds}) async {
    // Parse userIds từ chuỗi thành danh sách
    final newMemberIds = userIds.split(',').map((id) => id.trim()).where((id) => id.isNotEmpty).toList();
    
    await _handleApiCall(
      apiCall: () => _conversationService.addMembers(conversationId: conversationId, userIds: userIds),
      onSuccess: (_) {
        // Cập nhật conversation bằng cách thêm members vào danh sách members
        final updatedConversations = _conversations.map((c) {
          if (c.idConversation == conversationId) {
            // Tạo danh sách members mới bao gồm cả members cũ và members mới (không trùng lặp)
            final updatedMembers = <String>[...c.members];
            for (var newMemberId in newMemberIds) {
              if (!updatedMembers.contains(newMemberId)) {
                updatedMembers.add(newMemberId);
              }
            }
            return c.copyWith(members: updatedMembers);
          }
          return c;
        }).toList();
        _setState(conversations: updatedConversations);
      },
    );
  }

  // REMOVE MEMBER
  Future<void> removeMember({required String conversationId, required String userId}) async {
    await _handleApiCall(
      apiCall: () => _conversationService.removeMember(conversationId: conversationId, userId: userId),
      onSuccess: (_) {
        // Cập nhật conversation bằng cách xóa member khỏi danh sách members
        final updatedConversations = _conversations.map((c) {
          if (c.idConversation == conversationId) {
            // Tạo danh sách members mới không chứa userId đã xóa
            final updatedMembers = c.members.where((id) => id != userId).toList();
            return c.copyWith(members: updatedMembers);
          }
          return c;
        }).toList();
        _setState(conversations: updatedConversations);
      },
    );
  }

  // REMOVE CONVERSATION LOCAL
  void removeConversation(String conversationId) {
    _setState(conversations: _conversations.where((c) => c.idConversation != conversationId).toList());
  }

  // GET CONVERSATION BY ID
  ConversationModel? getConversationById(String conversationId) {
    try {
      return _conversations.firstWhere((c) => c.idConversation == conversationId);
    } catch (_) {
      return null;
    }
  }

  // GET CONVERSATION MEMBERS
  Future<List<String>> getConversationMembers({required String conversationId}) async {
    List<String>? result;
    await _handleApiCall(
      apiCall: () => _conversationService.getConversationMembers(conversationId: conversationId),
      onSuccess: (List<String> members) {
        result = members;
      },
    );
    return result ?? [];
  }
}
