import 'package:job_connect/features/mini_social/model/social_post_model.dart';

class SavedPostModel {
  final String idPost;
  final String idUser;
  final DateTime savedAt;
  final String folderName;
  final String note;
  final SocialPostModel? post;

  SavedPostModel({
    required this.idPost,
    required this.idUser,
    required this.savedAt,
    required this.folderName,
    required this.note,
    this.post,
  });

  factory SavedPostModel.fromJson(Map<String, dynamic> json) => SavedPostModel(
        idPost: json['idPost']?.toString() ?? '',
        idUser: json['idUser']?.toString() ?? '',
        savedAt: json['savedAt'] != null
            ? (json['savedAt'] is String
                ? DateTime.parse(json['savedAt'] as String)
                : DateTime.parse(json['savedAt'].toString()))
            : DateTime.now(),
        folderName: json['folderName']?.toString() ?? 'Bài viết yêu thích',
        note: json['note']?.toString() ?? '',
        post: json['post'] != null && json['post'] is Map<String, dynamic>
            ? SocialPostModel.fromJson(json['post'] as Map<String, dynamic>)
            : null,
      );

  Map<String, dynamic> toJson() => {
        'idPost': idPost,
        'idUser': idUser,
        'savedAt': savedAt.toIso8601String(),
        'folderName': folderName,
        'note': note,
        'post': post?.toJson(),
      };
}