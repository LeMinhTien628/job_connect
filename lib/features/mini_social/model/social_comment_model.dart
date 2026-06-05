class SocialCommentModel {
  final String idComment;
  final String idPost;
  final String idUser;
  final String? parentComment;
  final String content;
  final String? imageUrl;
  final String? icon;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final bool isEdited;
  final bool isLiked;
  final int likesCount;
  final int repliesCount;
  final String? userName;
  final String? avatarUrl;
  final bool canEdit;
  final bool canDelete;

  SocialCommentModel({
    required this.idComment,
    required this.idPost,
    required this.idUser,
    this.parentComment,
    required this.content,
    this.imageUrl,
    this.icon,
    required this.createdAt,
    this.updatedAt,
    this.isEdited = false,
    this.isLiked = false,
    this.likesCount = 0,
    this.repliesCount = 0,
    this.userName,
    this.avatarUrl,
    this.canEdit = false,
    this.canDelete = false,
  });

  factory SocialCommentModel.fromJson(Map<String, dynamic> json) =>
      SocialCommentModel(
        idComment: json['idComment'],
        idPost: json['idPost'],
        idUser: json['idUser'],
        parentComment: json['parentComment'],
        content: json['content'],
        imageUrl: json['imageUrl'],
        icon: json['icon'],
        createdAt: DateTime.parse(json['createdAt']),
        updatedAt: json['updatedAt'] != null ? DateTime.parse(json['updatedAt']) : null,
        isEdited: json['isEdited'] ?? false,
        isLiked: json['isLiked'] ?? false,
        likesCount: json['likesCount'] ?? 0,
        repliesCount: json['repliesCount'] ?? 0,
        userName: json['userName'],
        avatarUrl: json['avatarUrl'],
        canEdit: json['canEdit'] ?? false,
        canDelete: json['canDelete'] ?? false,
      );

  Map<String, dynamic> toJson() => {
        // API chỉ nhận: idPost, idUser, parentComment, content
        'idPost': idPost,
        'idUser': idUser,
        'parentComment': parentComment,
        'content': content,
      };

  SocialCommentModel copyWith({
    String? idComment,
    String? idPost,
    String? idUser,
    String? parentComment,
    String? content,
    String? imageUrl,
    String? icon,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isEdited,
    bool? isLiked,
    int? likesCount,
    int? repliesCount,
    String? userName,
    String? avatarUrl,
    bool? canEdit,
    bool? canDelete,
  }) {
    return SocialCommentModel(
      idComment: idComment ?? this.idComment,
      idPost: idPost ?? this.idPost,
      idUser: idUser ?? this.idUser,
      parentComment: parentComment ?? this.parentComment,
      content: content ?? this.content,
      imageUrl: imageUrl ?? this.imageUrl,
      icon: icon ?? this.icon,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isEdited: isEdited ?? this.isEdited,
      isLiked: isLiked ?? this.isLiked,
      likesCount: likesCount ?? this.likesCount,
      repliesCount: repliesCount ?? this.repliesCount,
      userName: userName ?? this.userName,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      canEdit: canEdit ?? this.canEdit,
      canDelete: canDelete ?? this.canDelete,
    );
  }

  bool get isRoot => parentComment == null;

  bool get isReply => parentComment != null;

  @override
  String toString() =>
      'SocialCommentModel(idComment: $idComment, idPost: $idPost, idUser: $idUser)';
}
