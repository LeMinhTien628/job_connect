import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:job_connect/appwrite/storage_appwrite_service.dart';
import 'package:job_connect/config/constant/app_images.dart';
import 'package:job_connect/config/error/server_exception.dart';
import 'package:job_connect/features/mini_social/model/social_comment_model.dart';
import 'package:job_connect/features/mini_social/service/social_comment_service.dart';
import 'package:job_connect/features/profile/model/user_model.dart';
import 'package:job_connect/features/profile/view_model/user_view_model.dart';

class SocialCommentViewModel extends ChangeNotifier {
  final SocialCommentService _commentService = SocialCommentService();
  final StorageAppwriteService _storageAppwriteService = StorageAppwriteService();

  // STATE
  bool _isLoading = false;
  String? _errorMessage;
  List<SocialCommentModel> _comments = [];
  final Map<String, UserModel> userCache = {}; // Cache user info

  // GETTERS
  List<SocialCommentModel> get comments => _comments;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  String resolveUsername(String id) => userCache[id]?.userName ?? "Người dùng $id";
  String resolveUserAvatar(String id) => userCache[id]?.avatarUrl ?? AppImages.defaultAvatar;

  // PRIVATE SET STATE
  void _setState({
    bool? isLoading,
    String? errorMessage,
    List<SocialCommentModel>? comments,
  }) {
    _isLoading = isLoading ?? _isLoading;
    _errorMessage = errorMessage;
    _comments = comments ?? _comments;
    notifyListeners();
  }

  // API HANDLER
  Future<void> _handleApiCall<T>({
    required Future<T> Function() apiCall,
    void Function(T)? onSuccess,
  }) async {
    _setState(isLoading: true, errorMessage: null);
    try {
      final result = await apiCall();
      if (onSuccess != null) onSuccess(result);
      _setState(isLoading: false);
    } on ServerException catch (e) {
      _setState(isLoading: false, errorMessage: e.err);
    } catch (e) {
      _setState(isLoading: false, errorMessage: e.toString());
    }
  }

  // GET COMMENTS BY POST
  Future<void> getCommentsByPost({required String postId}) async {
    await _handleApiCall<List<SocialCommentModel>>(
      apiCall: () => _commentService.getCommentsByPost(postId: postId),
      onSuccess: (data) {
        data.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        // Merge với state hiện tại để giữ lại trạng thái like
        _mergeCommentsWithExistingState(data);
      },
    );
  }

  // Merge comments mới với state hiện tại để giữ lại trạng thái like
  void _mergeCommentsWithExistingState(List<SocialCommentModel> newComments) {
    // Tạo map từ comments hiện tại để lookup nhanh
    final existingCommentsMap = <String, SocialCommentModel>{};
    for (var comment in _comments) {
      existingCommentsMap[comment.idComment] = comment;
    }

    // Merge: ưu tiên giá trị từ API, nhưng giữ lại trạng thái like local nếu API trả về false/null
    final mergedComments = newComments.map((newComment) {
      final existingComment = existingCommentsMap[newComment.idComment];
      
      // Nếu comment đã tồn tại trong state hiện tại
      if (existingComment != null) {
        // Nếu API trả về isLiked = true, ưu tiên giá trị từ API
        if (newComment.isLiked) {
          return newComment; // Giữ nguyên từ API
        }
        // Nếu API trả về isLiked = false/null nhưng local state là true (đã like)
        // Giữ lại trạng thái like local (có thể API chưa cập nhật)
        if (existingComment.isLiked && !newComment.isLiked) {
          return newComment.copyWith(
            isLiked: true, // Giữ lại trạng thái like từ local state
            likesCount: newComment.likesCount, // Cập nhật số lượng từ API
          );
        }
      }
      // Nếu comment mới hoặc không có conflict, giữ nguyên từ API
      return newComment;
    }).toList();

    _comments = mergedComments;
  }

  // GET REPLIES BY PARENT
  Future<void> getRepliesByParent({required String parentId}) async {
    await _handleApiCall<List<SocialCommentModel>>(
      apiCall: () => _commentService.getRepliesByParent(parentId: parentId),
      onSuccess: (data) {
        _comments = data;
      },
    );
  }

  // UPLOAD IMAGE
  Future<String?> uploadImage(String imagePath) async {
    try {
      final bucketId = dotenv.env['APPWRITE_BUCKET_ID_IMAGE'] ?? '';
      if (bucketId.isEmpty) {
        throw Exception('APPWRITE_BUCKET_ID_IMAGE chưa cấu hình');
      }
      
      final file = File(imagePath);
      final uploadedFile = await _storageAppwriteService.uploadFile(file, bucketId: bucketId);
      return _storageAppwriteService.getFileViewUrl(uploadedFile.$id, bucketId: bucketId);
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  // CREATE COMMENT
  Future<void> createComment({
    required SocialCommentModel newComment,
    UserViewModel? userVm,
    String? imagePath,
    String? icon,
  }) async {
    // Không set isLoading để tránh hiển thị loading state khi tạo comment
    // Comment sẽ được thêm vào danh sách ngay lập tức
    try {
      String finalContent = newComment.content;
      
      // Upload ảnh nếu có - ưu tiên ảnh
      if (imagePath != null && imagePath.isNotEmpty) {
        final imageUrl = await uploadImage(imagePath);
        // Đặt content = URL ảnh (API chỉ nhận content, không có imageUrl riêng)
        finalContent = imageUrl!;
      }
      // Nếu không có ảnh, content giữ nguyên (đã bao gồm text và icon nếu có)
      
      // Tạo comment - API chỉ nhận: idPost, idUser, parentComment, content
      final commentToCreate = newComment.copyWith(
        content: finalContent,
        // Lưu imageUrl vào model để hiển thị sau (từ API response)
        imageUrl: imagePath != null ? finalContent : null,
        icon: null, // Icon đã nằm trong content, không cần lưu riêng
      );
      
      final created = await _commentService.createComment(comment: commentToCreate);
      _comments.insert(0, created); // thêm vào đầu danh sách
      
      // Load user info cho comment mới nếu chưa có trong cache
      if (userVm != null && !userCache.containsKey(created.idUser)) {
        // Nếu là current user, sử dụng currentUser luôn
        if (userVm.currentUser?.idUser == created.idUser && userVm.currentUser != null) {
          userCache[created.idUser] = userVm.currentUser!;
          notifyListeners(); // Rebuild UI với user info mới
        } else {
          // Nếu không phải current user, load từ API (async, không block UI)
          _loadUserInfoForComment(created.idUser, userVm);
        }
      } else {
        // Nếu đã có user info, chỉ cần notify để rebuild UI
        notifyListeners();
      }
    } catch (e) {
      // Nếu lỗi, vẫn giữ nguyên danh sách comments hiện tại
      // Có thể show snackbar hoặc dialog để thông báo lỗi nếu cần
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  // Helper method để load user info cho comment
  Future<void> _loadUserInfoForComment(String userId, UserViewModel userVm) async {
    try {
      final user = await userVm.getViewUser(userId);
      if (user != null) {
        userCache[userId] = user;
        notifyListeners(); // Rebuild UI với user info mới
      }
    } catch (e) {
      // Bỏ qua lỗi, sẽ hiển thị "Người dùng $id" nếu không load được
    }
  }

  // UPDATE COMMENT
  Future<void> updateComment({
    required String id,
    required String userId,
    required String content,
  }) async {
    await _handleApiCall<void>(
      apiCall: () => _commentService.updateComment(
        id: id,
        userId: userId,
        content: content,
      ),
      onSuccess: (_) {
        // Cập nhật comment trong danh sách
        final index = _comments.indexWhere((c) => c.idComment == id);
        if (index != -1) {
          _comments[index] = _comments[index].copyWith(
            content: content,
          );
          notifyListeners();
        }
      },
    );
  }

  // DELETE COMMENT
  Future<void> deleteComment({
    required String id,
    required String userId,
  }) async {
    await _handleApiCall<void>(
      apiCall: () => _commentService.deleteComment(id: id, userId: userId),
      onSuccess: (_) {
        _comments.removeWhere((c) => c.idComment == id);
      },
    );
  }

  // LIKE COMMENT
  Future<void> likeComment({required String id, required String userId}) async {
    try {
      final result = await _commentService.likeComment(id: id, userId: userId);
      final isLiked = result['isLiked'] as bool? ?? false;
      final likesCount = result['likesCount'] as int? ?? 0;
      
      // Cập nhật trạng thái like trong danh sách comments
      final index = _comments.indexWhere((c) => c.idComment == id);
      if (index != -1) {
        _comments[index] = _comments[index].copyWith(
          isLiked: isLiked,
          likesCount: likesCount,
        );
        notifyListeners();
      }
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  // REPORT COMMENT
  Future<void> reportComment({
    required String id,
    required String reporterId,
    required String reason,
  }) async {
    try {
      await _commentService.reportComment(
        id: id,
        reporterId: reporterId,
        reason: reason,
      );
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  // REFRESH COMMENTS
  Future<void> refreshComments({required String postId}) async {
    // Load âm thầm không hiển thị loading UI
    try {
      final data = await _commentService.getCommentsByPost(postId: postId);
      data.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      _mergeCommentsWithExistingState(data);
      // Không set loading state, chỉ update data
    } catch (e) {
      // Silent fail - không hiển thị lỗi khi refresh
      debugPrint('Error refreshing comments: $e');
    }
  }

  // RESET STATE
  void resetState() {
    _setState(
      isLoading: false,
      errorMessage: null,
      comments: [],
    );
    userCache.clear();
  }

  /// Load comments và cache user info, UI sẽ rebuild dần
  Future<void> loadCommentsWithUsers({required String postId, required UserViewModel userVm}) async {
    _setState(isLoading: true);

    try {
      final data = await _commentService.getCommentsByPost(postId: postId);
      data.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      // Merge với state hiện tại để giữ lại trạng thái like
      _mergeCommentsWithExistingState(data);
      notifyListeners(); // rebuild ngay với danh sách comment

      // Load user info từng comment
      for (var comment in _comments) {
        if (!userCache.containsKey(comment.idUser)) {
          await userVm.getViewUser(comment.idUser);
          if (userVm.viewedUser != null) {
            userCache[comment.idUser] = userVm.viewedUser!;
            notifyListeners(); // rebuild mỗi khi có user info mới
          }
        }
      }
    } catch (e) {
      _setState(errorMessage: e.toString());
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}