import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:job_connect/config/constant/app_colors.dart';
import 'package:job_connect/config/enum/image_type.dart';
import 'package:job_connect/config/enum/privacy_type.dart';
import 'package:job_connect/config/utils/input_validators.dart';
import 'package:job_connect/config/utils/snackbar_app.dart';
import 'package:job_connect/config/widgets/custom_app_bar.dart';
import 'package:job_connect/config/widgets/custom_input_field.dart';
import 'package:job_connect/config/widgets/info_chip_width_delete.dart';
import 'package:job_connect/config/widgets/overlay_loading.dart';
import 'package:job_connect/config/widgets/section_title.dart';
import 'package:job_connect/config/widgets/unfocus_widget.dart';
import 'package:job_connect/config/utils/image_review_zoom.dart';
import 'package:job_connect/features/mini_social/model/social_groups_model.dart';
import 'package:job_connect/features/mini_social/view_model/social_groups_view_model.dart';
import 'package:job_connect/features/mini_social/widgets/social_post/compact_row_icons.dart';
import 'package:job_connect/features/mini_social/widgets/social_post/expanded_grid_icons.dart';
import 'package:job_connect/features/mini_social/widgets/social_post/hash_tag_card.dart';
import 'package:job_connect/features/mini_social/widgets/social_post/user_info_create_post.dart';
import 'package:job_connect/features/profile/view_model/user_view_model.dart';
import 'package:job_connect/features/profile/model/user_model.dart';
import 'package:provider/provider.dart';

class SocialEditGroupScreen extends StatefulWidget {
  final SocialGroupsModel group;

  const SocialEditGroupScreen({
    super.key,
    required this.group,
  });

  @override
  State<SocialEditGroupScreen> createState() => _SocialEditGroupScreenState();
}

class _SocialEditGroupScreenState extends State<SocialEditGroupScreen> with WidgetsBindingObserver {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameGroupCon = TextEditingController();
  final TextEditingController _decriptionGroupCon = TextEditingController();
  final TextEditingController _hashtagCon = TextEditingController();
  late final List<Map<String, dynamic>> kPostOptions;
  bool _isPublic = true;
  bool _showHashtagInput = false;
  String? _coverImagePath;
  String? _mainImagePath;
  List<String> _hashtags = [];
  late final SocialGroupsViewModel socialGroupsVm;
  late final UserViewModel userVm;
  
  // Lưu giá trị ban đầu để so sánh
  late final String _initialGroupName;
  late final String _initialDescription;
  late final bool _initialIsPublic;
  late final List<String> _initialHashtags;
  
  // Thông tin user (Quản trị viên)
  UserModel? _ownerUser;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    
    // Khởi tạo giá trị từ group hiện tại
    _nameGroupCon.text = widget.group.groupName;
    _decriptionGroupCon.text = widget.group.description ?? '';
    _isPublic = widget.group.privacy == PrivacyType.public.name;
    _hashtags = List<String>.from(widget.group.tags);
    
    // Lưu giá trị ban đầu để so sánh
    _initialGroupName = widget.group.groupName;
    _initialDescription = widget.group.description ?? '';
    _initialIsPublic = widget.group.privacy == PrivacyType.public.name;
    _initialHashtags = List<String>.from(widget.group.tags);

    kPostOptions = [
      {
        'icon': Icons.group,
        'label': 'Bạn bè của bạn',
        'color': Colors.redAccent,
        'onPressed': () {},
      },
      {
        'icon': Icons.public,
        'label': 'Công khai',
        'color': Colors.purple,
        'onPressed': _onToggleVisibility,
      },
      {
        'icon': Icons.tag,
        'label': 'Hashtag',
        'color': Colors.teal,
        'onPressed': _onShowHashtagInput,
      },
    ];
    socialGroupsVm = context.read<SocialGroupsViewModel>();
    userVm = context.read<UserViewModel>();
    
    // Load thông tin Quản trị viên
    _loadOwnerUser();
  }
  
  /// Load thông tin Quản trị viên
  Future<void> _loadOwnerUser() async {
    if (widget.group.createdBy != null && widget.group.createdBy!.isNotEmpty) {
      final user = await userVm.getViewUser(widget.group.createdBy!);
      if (mounted) {
        setState(() {
          _ownerUser = user;
        });
      }
    }
  }
  
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _nameGroupCon.dispose();
    _decriptionGroupCon.dispose();
    _hashtagCon.dispose();
    super.dispose();
  }
  
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Không cần xử lý gì ở đây
  }
  
  /// Kiểm tra xem có thay đổi nào không
  bool _hasChanges() {
    final nameChanged = _nameGroupCon.text.trim() != _initialGroupName;
    final descriptionChanged = _decriptionGroupCon.text.trim() != _initialDescription;
    final privacyChanged = _isPublic != _initialIsPublic;
    final hashtagsChanged = !_listEquals(_hashtags, _initialHashtags);
    final coverImageChanged = _coverImagePath != null;
    final avatarImageChanged = _mainImagePath != null;
    
    return nameChanged || descriptionChanged || privacyChanged || hashtagsChanged || coverImageChanged || avatarImageChanged;
  }
  
  /// So sánh 2 list
  bool _listEquals(List<String> list1, List<String> list2) {
    if (list1.length != list2.length) return false;
    for (var i = 0; i < list1.length; i++) {
      if (list1[i] != list2[i]) return false;
    }
    return true;
  }
  
  /// Xử lý khi back
  Future<void> _onBack() async {
    if (_hasChanges()) {
      final shouldPop = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Row(
            children: [
              Icon(Icons.warning, color: Colors.orange),
              SizedBox(width: 8.w),
              Text('Thoát?'),
            ],
          ),
          content: Text('Bạn có thay đổi chưa lưu. Bạn có muốn thoát không?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text('Hủy'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text('Thoát', style: TextStyle(color: Colors.red)),
            ),
          ],
        ),
      );
      
      if (shouldPop == true && mounted) {
        context.pop();
      }
    } else {
      context.pop();
    }
  }


  Future<void> _onPickImages(ImageType type) async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? pickedFile = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );

      if (pickedFile != null) {
        setState(() {
          if (type == ImageType.groupAvatar) {
            _mainImagePath = pickedFile.path;
          } else {
            _coverImagePath = pickedFile.path;
          }
        });
      }
    } catch (e) {
      if (mounted) {
        SnackbarApp.show(
          context,
          title: "Lỗi",
          message: "Không thể chọn ảnh: ${e.toString()}",
          backgroundColor: BackgroundColors.backgroundErrorPrimary,
        );
      }
    }
  }

  void _onToggleVisibility() {}

  void _onShowHashtagInput() {
    setState(() => _showHashtagInput = !_showHashtagInput);
  }

  Future<void> _onSubmitGroup() async {
    if (!_formKey.currentState!.validate()) return;

    List<String> urls = [];
    String? coverImageUrl = widget.group.coverImageUrl;
    String? avatarUrl = widget.group.avatarUrl;

    try {
      // Chỉ upload ảnh mới nếu có chọn ảnh mới
      if (_mainImagePath != null || _coverImagePath != null) {
        urls = await socialGroupsVm.uploadMainAndCoverImages(
          mainImagePath: _mainImagePath ?? '',
          coverImagePath: _coverImagePath ?? '',
        );
        if (urls.isNotEmpty && urls[0].isNotEmpty) {
          avatarUrl = urls[0];
        } else if (_mainImagePath == null) {
          // Nếu không chọn ảnh mới cho avatar, giữ nguyên
          avatarUrl = widget.group.avatarUrl;
        }
        if (urls.length > 1 && urls[1].isNotEmpty) {
          coverImageUrl = urls[1];
        } else if (_coverImagePath == null) {
          // Nếu không chọn ảnh mới cho cover, giữ nguyên
          coverImageUrl = widget.group.coverImageUrl;
        }
      }
    } catch (e) {
      if (mounted) {
        SnackbarApp.show(
          context,
          title: 'Lỗi tải ảnh',
          message: 'Không thể tải ảnh lên. Vui lòng thử lại!',
          backgroundColor: Colors.red,
        );
      }
      return;
    }

    await socialGroupsVm.updateGroup(
      id: widget.group.idGroup,
      userId: widget.group.createdBy ?? '',
      groupName: _nameGroupCon.text.trim(),
      description: _decriptionGroupCon.text.trim(),
      privacy: _isPublic ? PrivacyType.public.name : PrivacyType.private.name,
      coverImageUrl: coverImageUrl,
      avatarUrl: avatarUrl,
      requirePostApproval: widget.group.requirePostApproval,
      tags: _hashtags,
    );

    if (!mounted) return;

    if (socialGroupsVm.isSuccess) {
      // Reload lại group để đảm bảo UI được cập nhật với dữ liệu mới nhất từ server
      await socialGroupsVm.getGroupById(id: widget.group.idGroup);
      
      if (!mounted) return;
      
      context.pop();
      SnackbarApp.show(
        context,
        title: 'Thành công',
        message: 'Cập nhật nhóm thành công',
        backgroundColor: Colors.green,
      );
    } else {
      SnackbarApp.show(
        context,
        title: 'Thất bại',
        message: socialGroupsVm.errorMessage ?? 'Cập nhật nhóm thất bại',
        backgroundColor: Colors.red,
      );
    }
  }

  void _onExpandOptions() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: ExpandedGridIcons(
          options: kPostOptions,
          onCollapse: () => context.pop(),
        ),
      ),
    );
  }

  void _onAddHashtag() {
    final hashtagText = _hashtagCon.text.trim();
    if (hashtagText.isEmpty) return;

    final tags = hashtagText.split(' ').where((e) => e.isNotEmpty);

    setState(() {
      _hashtags.addAll(tags);
      _hashtagCon.clear();
      _showHashtagInput = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final socialGroupsVm = context.watch<SocialGroupsViewModel>();

    return OverlayLoading(
      isLoading: socialGroupsVm.isLoading,
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: CustomAppbar(
          backgroundColor: Colors.white,
          leading: IconButton(
            icon: Icon(Icons.close, color: Colors.black, size: 22.sp),
            onPressed: _onBack,
          ),
          title: Text(
            "Chỉnh sửa nhóm",
            style: TextStyle(fontWeight: FontWeight.w600, color: Colors.black, fontSize: 17.sp),
          ),
          actions: [
            Padding(
              padding: EdgeInsets.only(right: 12.w),
              child: TextButton(
                style: TextButton.styleFrom(
                  minimumSize: Size(40.w, 30.h),
                  padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
                  backgroundColor: theme.primaryColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                ),
                onPressed: _onSubmitGroup,
                child: Text(
                  "Lưu",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14.sp
                  ),
                ),
              ),
            )
          ],
        ),
        body: UnfocusWidget(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Consumer<SocialGroupsViewModel>(
                    builder: (context, groupVm, child) {
                      return UserInfoCreatePost(
                        user: _ownerUser,
                        roleName: _ownerUser?.role?.roleName ?? '',
                        groupName: widget.group.groupName,
                        isPublic: _isPublic,
                        userRoleName: "Quản trị viên",
                        iconRole: Icons.admin_panel_settings,
                      );
                    }
                  ),
                  SizedBox(height: 16.h),
                  SectionTitle(
                    title: 'Tên nhóm',
                    icon: Icons.group,
                    iconColor: theme.iconTheme.color,
                  ),
                  SizedBox(height: 8.h),
                  CustomInputField(
                    controller: _nameGroupCon,
                    keyboardType: TextInputType.text,
                    hintText: 'Nhập tên nhóm',
                    prefixIcon: Icon(Icons.group, color: Colors.grey, size: 20.sp),
                    fillColor: Colors.grey.shade50,
                    contentPadding: EdgeInsets.all(16.w),
                    validator: (value) => InputValidators.validate(
                      value: value,
                      hintText: 'Tên nhóm',
                      keyboardType: TextInputType.text,
                    ),
                  ),
                  SizedBox(height: 16.h),
                  SectionTitle(
                    title: 'Ảnh nhóm',
                    icon: Icons.photo,
                    iconColor: theme.iconTheme.color,
                  ),
                  SizedBox(height: 8.h),
                  GestureDetector(
                    onTap: () => _onPickImages(ImageType.groupAvatar),
                    child: Stack(
                      children: [
                        Container(
                          width: double.infinity,
                          height: 150.h,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12.r),
                            color: Colors.grey[300],
                            image: _mainImagePath != null
                                ? DecorationImage(
                                    image: FileImage(File(_mainImagePath!)),
                                    fit: BoxFit.cover,
                                  )
                                : (widget.group.avatarUrl != null && widget.group.avatarUrl!.isNotEmpty)
                                    ? DecorationImage(
                                        image: NetworkImage(widget.group.avatarUrl!),
                                        fit: BoxFit.cover,
                                      )
                                    : null,
                          ),
                          child: (_mainImagePath == null && (widget.group.avatarUrl == null || widget.group.avatarUrl!.isEmpty))
                              ? Center(
                                  child: Text(
                                    'Chọn ảnh nhóm',
                                    style: TextStyle(color: Colors.grey[700]),
                                  ),
                                )
                              : null,
                        ),
                        if (_mainImagePath != null || (widget.group.avatarUrl != null && widget.group.avatarUrl!.isNotEmpty))
                          Positioned(
                            top: 8.h,
                            right: 8.w,
                            child: GestureDetector(
                              onTap: () => setState(() => _mainImagePath = null),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Colors.black54,
                                  shape: BoxShape.circle,
                                ),
                                padding: EdgeInsets.all(4.w),
                                child: Icon(Icons.close, size: 18.sp, color: Colors.white),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  SizedBox(height: 16.h),
                  SectionTitle(
                    title: 'Ảnh bìa nhóm',
                    icon: Icons.picture_in_picture,
                    iconColor: theme.iconTheme.color,
                  ),
                  SizedBox(height: 8.h),
                  GestureDetector(
                    onTap: () {
                      // Luôn cho phép chọn ảnh mới khi tap
                      _onPickImages(ImageType.coverImage);
                    },
                    onLongPress: () {
                      // Long press để xem fullscreen nếu có ảnh
                      if (_coverImagePath != null) {
                        // Ảnh mới chọn từ local
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => Scaffold(
                              backgroundColor: Colors.black,
                              body: Stack(
                                children: [
                                  Center(
                                    child: InteractiveViewer(
                                      panEnabled: true,
                                      minScale: 0.8,
                                      maxScale: 4.0,
                                      child: Image.file(File(_coverImagePath!), fit: BoxFit.contain),
                                    ),
                                  ),
                                  Positioned(
                                    top: 40.h,
                                    right: 20.w,
                                    child: IconButton(
                                      icon: Icon(Icons.close, color: Colors.white, size: 30.sp),
                                      onPressed: () => Navigator.pop(context),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      } else if (widget.group.coverImageUrl != null && widget.group.coverImageUrl!.isNotEmpty) {
                        // Ảnh từ URL
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ImageReviewZoom(imageUrl: widget.group.coverImageUrl!),
                          ),
                        );
                      }
                    },
                    child: Stack(
                      children: [
                        Container(
                          width: double.infinity,
                          height: 150.h,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12.r),
                            color: Colors.grey[300],
                            image: _coverImagePath != null
                                ? DecorationImage(
                                    image: FileImage(File(_coverImagePath!)),
                                    fit: BoxFit.cover,
                                  )
                                : (widget.group.coverImageUrl != null && widget.group.coverImageUrl!.isNotEmpty)
                                    ? DecorationImage(
                                        image: NetworkImage(widget.group.coverImageUrl!),
                                        fit: BoxFit.cover,
                                      )
                                    : null,
                          ),
                          child: (_coverImagePath == null && (widget.group.coverImageUrl == null || widget.group.coverImageUrl!.isEmpty))
                              ? Center(
                                  child: Text(
                                    'Chọn ảnh bìa',
                                    style: TextStyle(color: Colors.grey[700]),
                                  ),
                                )
                              : null,
                        ),
                        if (_coverImagePath != null || (widget.group.coverImageUrl != null && widget.group.coverImageUrl!.isNotEmpty))
                          Positioned(
                            top: 8.h,
                            right: 8.w,
                            child: GestureDetector(
                              onTap: () => setState(() => _coverImagePath = null),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Colors.black54,
                                  shape: BoxShape.circle,
                                ),
                                padding: EdgeInsets.all(4.w),
                                child: Icon(Icons.close, size: 18.sp, color: Colors.white),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  SizedBox(height: 16.h),
                  SectionTitle(
                    title: 'Mô tả',
                    icon: Icons.description,
                    iconColor: theme.iconTheme.color,
                  ),
                  SizedBox(height: 8.h),
                  CustomInputField(
                    controller: _decriptionGroupCon,
                    keyboardType: TextInputType.text,
                    hintText: 'Nhập mô tả nhóm',
                    prefixIcon: Icon(Icons.description, color: Colors.grey, size: 20.sp),
                    fillColor: Colors.grey.shade50,
                    contentPadding: EdgeInsets.all(16.w),
                    maxLines: 3,
                    validator: (value) => InputValidators.validate(
                      value: value,
                      hintText: 'Mô tả nhóm',
                      keyboardType: TextInputType.text,
                    ),
                  ),
                  SizedBox(height: 8.h),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      SectionTitle(
                        title: 'Chế độ hiển thị:',
                        icon: _isPublic ? Icons.public : Icons.lock,
                        iconColor: theme.iconTheme.color,
                      ),
                      SectionTitle(
                        title: _isPublic ? 'công khai' : 'riêng tư',
                        fontWeight: FontWeight.normal,
                      ),
                      SizedBox(width: 12.w),
                      Switch(
                        value: _isPublic,
                        activeColor: Colors.blue,
                        onChanged: (val) {
                          setState(() => _isPublic = val);
                        },
                      ),
                    ],
                  ),
                  if (_hashtags.isNotEmpty) ...[
                    SizedBox(height: 16.h),
                    SectionTitle(
                      title: 'Hashtag',
                      icon: Icons.tag,
                      iconColor: theme.iconTheme.color,
                    ),
                    SizedBox(height: 8.h),
                    Wrap(
                      spacing: 8.w,
                      runSpacing: 8.h,
                      children: _hashtags.map((tag) {
                        return InfoChipWidthDelete(
                          tag: tag,
                          onDeleted: () {
                            setState(() {
                              _hashtags.remove(tag);
                            });
                          },
                        );
                      }).toList(),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        bottomNavigationBar: SizedBox(
          height: _showHashtagInput ? 220.h : 80.h,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_showHashtagInput) ...[
                HashtagCard(
                  controller: _hashtagCon,
                  onClose: () => setState(() => _showHashtagInput = false),
                  onSend: _onAddHashtag,
                ),
              ],
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  border: const Border(top: BorderSide(color: Colors.grey, width: 0.2)),
                ),
                child: CompactRowIcons(
                  onExpand: _onExpandOptions,
                  icons: kPostOptions.map((e) => {
                    'icon': e['icon'],
                    'color': e['color'],
                    'onPressed': e['onPressed'],
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

