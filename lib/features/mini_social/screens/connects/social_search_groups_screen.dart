import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:job_connect/config/constant/app_colors.dart';
import 'package:job_connect/config/enum/join_status.dart';
import 'package:job_connect/config/enum/shared_prefs_key.dart';
import 'package:job_connect/config/services/shared_prefs_service.dart';
import 'package:job_connect/config/utils/snackbar_app.dart';
import 'package:job_connect/config/widgets/background_empty_state.dart';
import 'package:job_connect/config/widgets/custom_app_bar_title_large.dart';
import 'package:job_connect/config/widgets/custom_search_bar.dart';
import 'package:job_connect/config/widgets/unfocus_widget.dart';
import 'package:job_connect/features/mini_social/model/social_groups_model.dart';
import 'package:job_connect/features/mini_social/view_model/social_groups_view_model.dart';
import 'package:job_connect/features/mini_social/widgets/connect/group_item_card.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SocialSearchGroupsScreen extends StatefulWidget {
  final String idUser;
  final bool isLoggedIn;

  const SocialSearchGroupsScreen({
    super.key,
    required this.idUser,
    required this.isLoggedIn,
  });

  @override
  State<SocialSearchGroupsScreen> createState() => _SocialSearchGroupsScreenState();
}

class _SocialSearchGroupsScreenState extends State<SocialSearchGroupsScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  bool _isLoading = false;
  List<SocialGroupsModel> _searchResults = [];
  List<SocialGroupsModel> _myGroups = [];
  List<SocialGroupsModel> _joinedGroups = [];
  List<SocialGroupsModel> _pendingGroups = [];
  String _lastSearchQuery = '';
  List<String> _searchHistory = [];
  bool _showHistory = false;

  @override
  void initState() {
    super.initState();
    _loadUserGroups();
    _loadSearchHistory();
    _searchFocusNode.addListener(() {
      setState(() {
        _showHistory = _searchFocusNode.hasFocus && _searchController.text.isEmpty;
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  Future<void> _loadSearchHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final sharedPrefsService = SharedPrefsService(prefs: prefs);
      final historyJson = sharedPrefsService.getString(SharedPrefsKey.groupSearchHistory);
      
      if (historyJson != null) {
        final List<dynamic> decoded = jsonDecode(historyJson);
        setState(() {
          _searchHistory = decoded.cast<String>();
        });
      }
    } catch (e) {
      // Ignore error
    }
  }

  Future<void> _saveSearchHistory(String query) async {
    if (query.trim().isEmpty) return;
    
    try {
      final prefs = await SharedPreferences.getInstance();
      final sharedPrefsService = SharedPrefsService(prefs: prefs);
      
      // Xóa query nếu đã tồn tại
      _searchHistory.remove(query.trim());
      // Thêm vào đầu danh sách
      _searchHistory.insert(0, query.trim());
      // Giới hạn tối đa 10 lịch sử
      if (_searchHistory.length > 10) {
        _searchHistory = _searchHistory.take(10).toList();
      }
      
      // Lưu vào SharedPreferences
      final historyJson = jsonEncode(_searchHistory);
      await sharedPrefsService.saveString(SharedPrefsKey.groupSearchHistory, historyJson);
      
      setState(() {});
    } catch (e) {
      // Ignore error
    }
  }

  Future<void> _deleteSearchHistory(String query) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final sharedPrefsService = SharedPrefsService(prefs: prefs);
      
      _searchHistory.remove(query);
      final historyJson = jsonEncode(_searchHistory);
      await sharedPrefsService.saveString(SharedPrefsKey.groupSearchHistory, historyJson);
      
      setState(() {});
    } catch (e) {
      // Ignore error
    }
  }

  Future<void> _clearAllHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final sharedPrefsService = SharedPrefsService(prefs: prefs);
      
      _searchHistory.clear();
      await sharedPrefsService.remove(SharedPrefsKey.groupSearchHistory);
      
      setState(() {});
    } catch (e) {
      // Ignore error
    }
  }

  void _onSelectHistory(String query) {
    _searchController.text = query;
    _searchFocusNode.unfocus();
    setState(() {
      _showHistory = false;
    });
    _onSearchChanged(query);
  }

  Future<void> _loadUserGroups() async {
    final groupsVM = context.read<SocialGroupsViewModel>();
    await groupsVM.getGroupsWithJoinStatus(userId: widget.idUser);
    
    if (mounted) {
      setState(() {
        _myGroups = groupsVM.myGroups;
        _joinedGroups = groupsVM.joinedGroups;
        _pendingGroups = groupsVM.pendingGroups;
      });
    }
  }

  Future<void> _onSearchChanged(String value) async {
    final query = value.trim();
    
    // Nếu query rỗng, clear kết quả và hiển thị lịch sử nếu đang focus
    if (query.isEmpty) {
      setState(() {
        _isLoading = false;
        _searchResults = [];
        _lastSearchQuery = '';
        _showHistory = _searchFocusNode.hasFocus;
      });
      return;
    }

    // Nếu query giống lần search trước, không search lại
    if (query == _lastSearchQuery && _searchResults.isNotEmpty) {
      return;
    }

    // Debounce: đợi 500ms sau khi user ngừng gõ
    await Future.delayed(const Duration(milliseconds: 500));
    
    // Kiểm tra lại query sau khi debounce
    final currentQuery = _searchController.text.trim();
    if (currentQuery != query || currentQuery.isEmpty) {
      return;
    }

    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _lastSearchQuery = query;
      _searchResults = []; // Clear kết quả cũ
    });

    try {
      final groupsVM = context.read<SocialGroupsViewModel>();
      
      // Lưu số lượng nhóm trước khi search để so sánh
      final groupsCountBefore = groupsVM.allGroups.length;
      
      await groupsVM.searchGroups(query);

      if (mounted) {
        final finalQuery = _searchController.text.trim();
        // Chỉ cập nhật nếu query vẫn giống
        if (finalQuery == query) {
          // Kiểm tra xem có lỗi không
          if (groupsVM.errorMessage != null) {
            setState(() {
              _isLoading = false;
              _searchResults = [];
            });
            SnackbarApp.show(
              context,
              title: 'Lỗi',
              message: 'Không thể tìm kiếm: ${groupsVM.errorMessage}',
              backgroundColor: BackgroundColors.backgroundErrorPrimary,
            );
            return;
          }
          
          // Lấy kết quả từ allGroups sau khi search
          final searchResults = groupsVM.allGroups;
          
          // Kiểm tra: nếu số lượng nhóm giống như trước khi search và có nhiều nhóm,
          // có thể API không hoạt động đúng
          if (searchResults.length == groupsCountBefore && groupsCountBefore > 10) {
            // Có thể API trả về tất cả nhóm, cần filter client-side
            final filteredResults = searchResults.where((group) {
              final groupName = group.groupName.toLowerCase();
              final description = (group.description ?? '').toLowerCase();
              final searchLower = query.toLowerCase();
              return groupName.contains(searchLower) || description.contains(searchLower);
            }).toList();
            
            setState(() {
              _isLoading = false;
              _searchResults = filteredResults;
            });
          } else {
            // API đã filter đúng, dùng kết quả trực tiếp
            setState(() {
              _isLoading = false;
              _searchResults = List.from(searchResults);
            });
          }
          
          // Lưu vào lịch sử tìm kiếm
          await _saveSearchHistory(query);
        } else {
          // Query đã thay đổi, không cập nhật
          setState(() {
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _searchResults = [];
          _lastSearchQuery = '';
        });
        SnackbarApp.show(
          context,
          title: 'Lỗi',
          message: 'Lỗi khi tìm kiếm: $e',
          backgroundColor: BackgroundColors.backgroundErrorPrimary,
        );
      }
    }
  }

  JoinStatus _getJoinStatus(SocialGroupsModel group) {
    if (_myGroups.any((g) => g.idGroup == group.idGroup)) {
      return JoinStatus.myGroup;
    }
    if (_joinedGroups.any((g) => g.idGroup == group.idGroup)) {
      return JoinStatus.joined;
    }
    if (_pendingGroups.any((g) => g.idGroup == group.idGroup)) {
      return JoinStatus.pending;
    }
    return JoinStatus.canJoin;
  }

  void _onGoToGroup(SocialGroupsModel group) {
    final groupsVM = context.read<SocialGroupsViewModel>();
    final isPublic = group.privacy.toLowerCase() == 'public';
    
    // Kiểm tra xem có phải nhóm của user không (kiểm tra trong myGroups trước, sau đó mới so sánh createdBy)
    final isMyGroup = groupsVM.myGroups.any((g) => g.idGroup == group.idGroup) ||
        (group.createdBy != null && 
         group.createdBy!.isNotEmpty && 
         group.createdBy == widget.idUser);
    
    final isJoined = groupsVM.isUserMember(groupId: group.idGroup);
    final isPending = groupsVM.isUserPending(groupId: group.idGroup);
    
    final canAccess = isPublic || isMyGroup || isJoined || isPending;
    
    if (!canAccess) {
      SnackbarApp.show(
        context,
        title: 'Nhóm riêng tư',
        message: 'Bạn chưa tham gia nhóm này. Vui lòng tham gia để xem nội dung.',
        backgroundColor: BackgroundColors.backgroundWarningPrimary,
      );
      return;
    }
    
    context.push(
      '/social/group',
      extra: {
        'idGroup': group.idGroup,
        'isLoggedIn': widget.isLoggedIn,
        'idUser': widget.idUser,
      },
    );
  }

  void _onJoinGroup(SocialGroupsModel group) {
    final groupsVM = context.read<SocialGroupsViewModel>();
    groupsVM.joinGroup(
      idGroup: group.idGroup,
      userId: widget.idUser,
    );
    
    if (groupsVM.isSuccess) {
      SnackbarApp.show(
        context,
        title: 'Thành công',
        message: 'Đã tham gia nhóm thành công',
        backgroundColor: BackgroundColors.backgroundSuccessPrimary,
      );
      _loadUserGroups();
    } else if (groupsVM.errorMessage != null) {
      SnackbarApp.show(
        context,
        title: 'Tham gia nhóm thất bại',
        message: 'Lỗi: ${groupsVM.errorMessage}',
        backgroundColor: BackgroundColors.backgroundErrorPrimary,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasQuery = _searchController.text.trim().isNotEmpty;
    final displayGroups = hasQuery ? _searchResults : [];

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: CustomAppbarTitleLarge(
        title: 'Tìm kiếm nhóm',
      ),
      body: UnfocusWidget(
        child: Column(
          children: [
            // Search bar
            Container(
              padding: EdgeInsets.all(16.w),
              color: theme.scaffoldBackgroundColor,
              child: CustomSearchBar(
                controller: _searchController,
                focusNode: _searchFocusNode,
                hintText: 'Tìm kiếm nhóm theo tên, mô tả...',
                borderRadius: 30.r,
                onChanged: (value) {
                  setState(() {
                    _showHistory = _searchFocusNode.hasFocus && value.trim().isEmpty;
                  });
                  _onSearchChanged(value);
                },
                onSubmitted: (value) {
                  _searchFocusNode.unfocus();
                  setState(() {
                    _showHistory = false;
                  });
                  _onSearchChanged(value);
                },
              ),
            ),
            
            // Lịch sử tìm kiếm
            if (_showHistory && _searchHistory.isNotEmpty)
              Container(
                constraints: BoxConstraints(maxHeight: 300.h),
                color: theme.scaffoldBackgroundColor,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 0.h),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Lịch sử tìm kiếm',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          TextButton(
                            onPressed: _clearAllHistory,
                            child: Text(
                              'Xóa tất cả',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.error,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        shrinkWrap: true,
                        padding: EdgeInsets.zero,
                        itemCount: _searchHistory.length,
                        itemBuilder: (context, index) {
                          final historyItem = _searchHistory[index];
                          return ListTile(
                            leading: Icon(
                              Icons.history_rounded,
                              color: theme.hintColor,
                              size: 20.sp,
                            ),
                            title: Text(historyItem),
                            trailing: IconButton(
                              icon: Icon(
                                Icons.close,
                                size: 18.sp,
                                color: theme.hintColor,
                              ),
                              onPressed: () => _deleteSearchHistory(historyItem),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                            ),
                            onTap: () => _onSelectHistory(historyItem),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            
            // Results
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : hasQuery && displayGroups.isEmpty
                      ? BackgroundEmptyState(
                          isLoading: false,
                          iconData: Icons.search_off_rounded,
                          title: 'Không tìm thấy nhóm',
                          subTitle: 'Không có nhóm nào khớp với từ khóa "${_searchController.text}"',
                          onRefresh: () {},
                        )
                      : !hasQuery
                          ? BackgroundEmptyState(
                              isLoading: false,
                              iconData: Icons.search_rounded,
                              title: 'Tìm kiếm nhóm',
                              subTitle: 'Nhập từ khóa để tìm kiếm nhóm',
                              onRefresh: () {},
                            )
                          : ListView.builder(
                              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
                              itemCount: displayGroups.length,
                              itemBuilder: (context, index) {
                                final group = displayGroups[index];
                                return GroupItemCard(
                                  group: group,
                                  joinStatus: _getJoinStatus(group),
                                  onJoinGroup: _onJoinGroup,
                                  onTap: (id) => _onGoToGroup(group),
                                );
                              },
                            ),
            ),
          ],
        ),
      ),
    );
  }
}

