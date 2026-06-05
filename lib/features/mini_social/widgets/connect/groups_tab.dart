import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:job_connect/config/enum/join_status.dart';
import 'package:job_connect/config/widgets/background_empty_state.dart';
import 'package:job_connect/config/widgets/background_error_state.dart';
import 'package:job_connect/config/widgets/custom_buttom_leading_icon.dart';
import 'package:job_connect/config/widgets/custom_search_bar.dart';
import 'package:job_connect/config/widgets/section_title.dart';
import 'package:job_connect/config/widgets/unfocus_widget.dart';
import 'package:job_connect/features/mini_social/model/social_groups_model.dart';
import 'package:job_connect/features/mini_social/view_model/social_groups_view_model.dart';
import 'package:job_connect/features/mini_social/widgets/connect/group_item_card.dart';
import 'package:job_connect/features/mini_social/widgets/connect/groups_tab_shimmer.dart';
import 'package:provider/provider.dart';

class GroupsTab extends StatefulWidget {
  final bool isLoading;
  final String? errorMessage;
  final List<SocialGroupsModel> joinedGroups;
  final List<SocialGroupsModel> notJoinedGroups;
  final List<SocialGroupsModel> pendingGroups;
  final List<SocialGroupsModel> myGroups;
  final Future<void> Function() onRefresh;
  final void Function(SocialGroupsModel group)? onJoinGroup;
  final void Function(SocialGroupsModel group)? onTapGroup;
  final VoidCallback? onCreateGroup;
  final void Function(String id)? onDeleteGroup;

  const GroupsTab({
    super.key,
    required this.isLoading,
    required this.errorMessage,
    required this.joinedGroups,
    required this.pendingGroups,
    required this.notJoinedGroups,
    required this.myGroups,
    required this.onRefresh,
    this.onJoinGroup,
    this.onTapGroup,
    this.onCreateGroup,
    this.onDeleteGroup,
  });

  @override
  State<GroupsTab> createState() => _GroupsTabState();
}

class _GroupsTabState extends State<GroupsTab> {
  final TextEditingController _searchController = TextEditingController();
  List<SocialGroupsModel> _searchResults = [];
  bool _isLoadingSearch = false;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _onSearchChanged() async {
    final query = _searchController.text.trim();
    
    if (query.isEmpty) {
      setState(() {
        _isLoadingSearch = false;
        _searchResults = [];
      });
      return;
    }

    // Debounce: đợi 500ms sau khi user ngừng gõ
    await Future.delayed(const Duration(milliseconds: 500));
    
    // Kiểm tra lại query sau khi debounce
    if (_searchController.text.trim() != query) {
      return; // User đã gõ thêm, bỏ qua kết quả này
    }

    if (!mounted) return;

    setState(() {
      _isLoadingSearch = true;
    });

    try {
      final groupsVM = context.read<SocialGroupsViewModel>();
      await groupsVM.searchGroups(query);

      if (mounted && _searchController.text.trim() == query) {
        setState(() {
          _isLoadingSearch = false;
          // Lấy kết quả từ allGroups sau khi search
          _searchResults = groupsVM.allGroups;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingSearch = false;
          _searchResults = [];
        });
      }
    }
  }

  List<SocialGroupsModel> _getDisplayGroups() {
    if (_searchController.text.trim().isNotEmpty) {
      return _searchResults;
    }
    
    // Kết hợp tất cả groups theo thứ tự: myGroups, joinedGroups, pendingGroups, notJoinedGroups
    return [
      ...widget.myGroups,
      ...widget.joinedGroups,
      ...widget.pendingGroups,
      ...widget.notJoinedGroups,
    ];
  }

  JoinStatus _getJoinStatus(SocialGroupsModel group) {
    if (widget.myGroups.any((g) => g.idGroup == group.idGroup)) {
      return JoinStatus.myGroup;
    }
    if (widget.joinedGroups.any((g) => g.idGroup == group.idGroup)) {
      return JoinStatus.joined;
    }
    if (widget.pendingGroups.any((g) => g.idGroup == group.idGroup)) {
      return JoinStatus.pending;
    }
    return JoinStatus.canJoin;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (widget.isLoading) return const GroupsTabShimmer();

    if (widget.errorMessage != null) {
      return BackgroundErrorState(
        title: 'Lỗi khi tải danh sách nhóm: ${widget.errorMessage}',
        onRetry: widget.onRefresh,
      );
    }

    final displayGroups = _getDisplayGroups();
    final isSearching = _searchController.text.trim().isNotEmpty;

    return UnfocusWidget(
      child: RefreshIndicator(
        onRefresh: widget.onRefresh,
        child: ListView(
          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
          children: [
            SizedBox(height: 4.h),
            CustomSearchBar(
              controller: _searchController,
              hintText: 'Tìm kiếm nhóm',
              borderRadius: 30.r,
              onChanged: (value) {
                // Trigger search khi text thay đổi
                _onSearchChanged();
              },
            ),
            SizedBox(height: 20.h),
            
            if (_isLoadingSearch)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(20.0),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (isSearching && displayGroups.isEmpty)
              BackgroundEmptyState(
                onRefresh: widget.onRefresh,
                title: 'Không tìm thấy nhóm',
                subTitle: 'Không có nhóm nào khớp với từ khóa "${_searchController.text}"',
                iconData: Icons.search_off_rounded,
              )
            else if (!isSearching && displayGroups.isEmpty)
              BackgroundEmptyState(
                onRefresh: widget.onRefresh,
                title: 'Không có nhóm nào để hiển thị',
                iconData: Icons.group,
              )
            else ...[
              if (isSearching) ...[
                // Hiển thị kết quả tìm kiếm
                ...displayGroups.map(
                  (group) => GroupItemCard(
                    group: group,
                    joinStatus: _getJoinStatus(group),
                    onJoinGroup: widget.onJoinGroup,
                    onTap: (id) => widget.onTapGroup?.call(group),
                    onDeleteGroup: widget.onDeleteGroup,
                  ),
                ),
              ] else ...[
                // Hiển thị theo sections như cũ
                if (widget.myGroups.isNotEmpty) ...[
                  const SectionTitle(
                    title: 'Nhóm của bạn',
                    icon: Icons.contacts_sharp,
                  ),
                  SizedBox(height: 12.h),
                  ...widget.myGroups.map(
                    (group) => GroupItemCard(
                      group: group,
                      joinStatus: JoinStatus.myGroup,
                      onTap: (id) => widget.onTapGroup?.call(group),
                      onDeleteGroup: widget.onDeleteGroup,
                    ),
                  ),
                  SizedBox(height: 12.h),
                ],
                if (widget.joinedGroups.isNotEmpty) ...[
                  const SectionTitle(
                    title: 'Nhóm đã tham gia',
                    icon: Icons.group_outlined,
                  ),
                  SizedBox(height: 12.h),
                  ...widget.joinedGroups.map(
                    (group) => GroupItemCard(
                      group: group,
                      joinStatus: JoinStatus.joined,
                      onTap: (id) => widget.onTapGroup?.call(group),
                    ),
                  ),
                  SizedBox(height: 12.h),
                ],
                if (widget.pendingGroups.isNotEmpty) ...[
                  const SectionTitle(
                    title: 'Nhóm đang chờ duyệt',
                    icon: Icons.lock_clock,
                  ),
                  SizedBox(height: 12.h),
                  ...widget.pendingGroups.map(
                    (group) => GroupItemCard(
                      group: group,
                      joinStatus: JoinStatus.pending,
                      onTap: (id) => widget.onTapGroup?.call(group),
                    ),
                  ),
                  SizedBox(height: 12.h),
                ],
                if (widget.notJoinedGroups.isNotEmpty) ...[
                  const SectionTitle(
                    title: 'Nhóm có thể tham gia',
                    icon: Icons.group_add_outlined,
                  ),
                  SizedBox(height: 12.h),
                  ...widget.notJoinedGroups.map(
                    (group) => GroupItemCard(
                      group: group,
                      joinStatus: JoinStatus.canJoin,
                      onJoinGroup: widget.onJoinGroup,
                      onTap: (id) => widget.onTapGroup?.call(group),
                    ),
                  ),
                ],
              ],
      
              if (!isSearching) ...[
                SizedBox(height: 12.h),
                CustomButtomLeadingIcon(
                  onPressed: widget.onCreateGroup ?? () {},
                  text: 'Tạo nhóm mới',
                  icon: Icons.create_outlined,
                  iconColor: theme.colorScheme.onPrimary,
                  backgroundColor: theme.primaryColor,
                  textColor: theme.colorScheme.onPrimary,
                  borderRadius: 50.r,
                ),
              ],
              SizedBox(height: 12.h),
            ],
          ],
        ),
      ),
    );
  }
}