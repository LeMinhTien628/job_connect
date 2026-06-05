import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:job_connect/config/constant/app_colors.dart';
import 'package:job_connect/config/utils/dialog_utils.dart';
import 'package:job_connect/config/utils/snackbar_app.dart';
import 'package:job_connect/features/job/model/job_application_model.dart';
import 'package:job_connect/features/job/model/job_posting_model.dart';
import 'package:job_connect/features/job/service/job_posting_service.dart';
import 'package:job_connect/recruiter_app/features/post/screens/hr_edit_detail_post_job_screen.dart';
import 'hr_job_detail_screen.dart';

class JobListScreen extends StatefulWidget {
  final List<JobPostingModel> jobpostingList;
  final List<JobApplicationModel> jobApplications;
  const JobListScreen({
    super.key,
    required this.jobpostingList,
    required this.jobApplications,
  });

  @override
  State<JobListScreen> createState() => _JobListScreenState();
}

class _JobListScreenState extends State<JobListScreen> {
  String _currentFilter = "Tất cả";
  String _searchKeyword = "";
  bool _isSearching = false;
  final TextEditingController _searchController = TextEditingController();
  final JobPostingService _jobPostingService = JobPostingService();
  late List<JobPostingModel> _jobList;
  late List<JobApplicationModel> _jobApplications;

  // ignore: unused_field
  final List<String> _filterOptions = [
    "Tất cả",
    "Đang tuyển",
    "Đã đóng",
    "Chờ duyệt",
    "Chỉnh sửa",
    "Tin gấp",
  ];

  @override
  void initState() {
    super.initState();
    _jobList = List.from(widget.jobpostingList);
    _jobApplications = List.from(widget.jobApplications);
  }

  List<JobPostingModel> get _filteredJobs {
    List<JobPostingModel> jobs;
    if (_currentFilter == "Tất cả") {
      jobs = _jobList;
    } else if (_currentFilter == "Tin gấp") {
      jobs = _jobList.where((job) => job.isFeatured == 1).toList();
    } else {
      String status = _mapFilterToPostStatus(_currentFilter);
      jobs =
          _jobList
              .where((job) => job.postStatus == status)
              .toList();
    }
    // Lọc theo từ khóa tìm kiếm nếu có
    if (_searchKeyword.trim().isNotEmpty) {
      final keyword = _searchKeyword.trim().toLowerCase();
      jobs =
          jobs
              .where(
                (job) =>
                    job.title.toLowerCase().contains(keyword) ||
                    job.location.toLowerCase().contains(keyword) ||
                    job.description.toLowerCase().contains(keyword),
              )
              .toList();
    }
    return jobs;
  }

  String _mapFilterToPostStatus(String filter) {
    switch (filter) {
      case "Đang tuyển":
        return "open";
      case "Đã đóng":
        return "closed";
      case "Chờ duyệt":
        return "waiting";
      case "Chỉnh sửa":
        return "editing";
      default:
        return "open";
    }
  }

  String _mapPostStatusToFilter(String postStatus) {
    switch (postStatus) {
      case "open":
        return "Đang tuyển";
      case "closed":
        return "Đã đóng";
      case "waiting":
        return "Chờ duyệt";
      case "editing":
        return "Chỉnh sửa";
      default:
        return "Đang tuyển";
    }
  }

  void _startSearch() {
    setState(() {
      _isSearching = true;
      _searchController.text = _searchKeyword;
    });
  }

  void _stopSearch() {
    setState(() {
      _isSearching = false;
      _searchKeyword = "";
      _searchController.clear();
    });
  }

  void _onSearchChanged(String value) {
    setState(() {
      _searchKeyword = value;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: const Color(0xFFF7F9FC),
        appBar: AppBar(
          leading: IconButton(
            icon: Icon(Icons.arrow_back_ios_new, color: Colors.black87, size: 20.sp),
            onPressed: () => context.pop(),
          ),
          elevation: 0,
          backgroundColor: Colors.white,
          foregroundColor: Colors.black87,
          title:
              _isSearching
                  ? TextField(
                    controller: _searchController,
                    autofocus: true,
                    decoration: const InputDecoration(
                      hintText: "Tìm kiếm công việc...",
                      border: InputBorder.none,
                    ),
                    onChanged: _onSearchChanged,
                    onSubmitted: (_) {
                      setState(() {
                        _searchKeyword = _searchController.text;
                      });
                    },
                  )
                  : Text(
                    'Công việc của tôi',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 22.sp,
                      color: Colors.black87,
                    ),
                  ),
          actions:
              _isSearching
                  ? [
                    IconButton(
                      icon: Icon(Icons.clear, size: 24.sp),
                      onPressed: () {
                        if (_searchController.text.isNotEmpty) {
                          _searchController.clear();
                          _onSearchChanged('');
                        } else {
                          _stopSearch();
                        }
                      },
                    ),
                  ]
                  : [
                    IconButton(
                      icon: Icon(Icons.search, size: 24.sp),
                      onPressed: _startSearch,
                    ),
                  ],
        ),
        body: Column(
          children: [_buildStatFilterBar(), Expanded(child: _buildJobList())],
        ),
        // floatingActionButton: FloatingActionButton.extended(
        //   onPressed: () {
        //     // Navigator.push(context,
        //     // MaterialPageRoute(builder: (contetx)=> RecruiterProfilePage(
        //     //   recruiterId: widget.userAccount.idUser,
        //     //   account: widget.userAccount,
        //     // )));
        //   },
        //   backgroundColor: const Color(0xFF3366FF),
        //   icon: const Icon(Icons.add, color: Colors.white),
        //   label: const Text("Tạo công việc", style: TextStyle(color: Colors.white)),
        // ),
      ),
    );
  }

  Widget _buildStatFilterBar() {
    int total = _jobList.length;
    int open =
        _jobList.where((job) => job.postStatus == 'open').length;
    int closed =
        _jobList.where((job) => job.postStatus == 'closed').length;
    int waiting =
        _jobList
            .where((job) => job.postStatus == 'waiting')
            .length;
    int editing =
        _jobList
            .where((job) => job.postStatus == 'editing')
            .length;
    int featured =
        _jobList.where((job) => job.isFeatured == 1).length;

    List<_StatFilterItem> items = [
      _StatFilterItem(
        label: "Tất cả",
        count: total,
        icon: Icons.list,
        color: const Color(0xFF3366FF),
        filter: "Tất cả",
      ),
      _StatFilterItem(
        label: "Đang tuyển",
        count: open,
        icon: Icons.check_circle_outline,
        color: Colors.green,
        filter: "Đang tuyển",
      ),
      _StatFilterItem(
        label: "Đã đóng",
        count: closed,
        icon: Icons.block,
        color: Colors.red,
        filter: "Đã đóng",
      ),
      _StatFilterItem(
        label: "Chờ duyệt",
        count: waiting,
        icon: Icons.hourglass_empty,
        color: Colors.orange,
        filter: "Chờ duyệt",
      ),
      _StatFilterItem(
        label: "Chỉnh sửa",
        count: editing,
        icon: Icons.edit,
        color: Colors.blueGrey,
        filter: "Chỉnh sửa",
      ),
      _StatFilterItem(
        label: "Tin gấp",
        count: featured,
        icon: Icons.priority_high,
        color: Colors.red,
        filter: "Tin gấp",
      ),
    ];

    return Container(
      margin: EdgeInsets.all(16.w),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children:
              items.map((item) {
                final isSelected = _currentFilter == item.filter;
                return Container(
                  width: 120.w,
                  margin: EdgeInsets.symmetric(horizontal: 4.w),
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        _currentFilter = item.filter;
                      });
                    },
                    child: Container(
                      padding: EdgeInsets.all(12.w),
                      decoration: BoxDecoration(
                        color:
                            isSelected
                                ? item.color.withValues(alpha: 0.08)
                                : Colors.white,
                        borderRadius: BorderRadius.circular(12.r),
                        border: Border.all(
                          color: isSelected ? item.color : Colors.grey.shade200,
                          width: isSelected ? 2 : 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 10,
                            offset: Offset(0, 2.h),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(item.icon, color: item.color, size: 20.sp),
                          SizedBox(height: 8.h),
                          Text(
                            item.count.toString(),
                            style: TextStyle(
                              fontSize: 20.sp,
                              fontWeight: FontWeight.bold,
                              color: item.color,
                            ),
                          ),
                          SizedBox(height: 4.h),
                          Text(
                            item.label,
                            style: TextStyle(
                              fontSize: 12.sp,
                              color: isSelected ? item.color : Colors.black87,
                              fontWeight:
                                  isSelected
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
        ),
      ),
    );
  }

  Widget _buildJobList() {
    return _filteredJobs.isEmpty
        ? _buildEmptyState()
        : ListView.builder(
          padding: EdgeInsets.all(16.w),
          itemCount: _filteredJobs.length,
          itemBuilder: (context, index) {
            final job = _filteredJobs[index];
            return _buildJobCard(job);
          },
        );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off, size: 80.sp, color: Colors.grey.shade400),
          SizedBox(height: 16.h),
          Text(
            "Không tìm thấy công việc nào",
            style: TextStyle(
              fontSize: 18.sp,
              fontWeight: FontWeight.bold,
              color: Colors.grey.shade700,
            ),
          ),
          SizedBox(height: 8.h),
          Text(
            "Hãy thử bỏ bộ lọc hoặc tạo công việc mới",
            style: TextStyle(fontSize: 14.sp, color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }

  Widget _buildJobCard(JobPostingModel job) {
    Color statusColor;
    Widget statusIcon;
    String statusText = _mapPostStatusToFilter(job.postStatus);

    switch (job.postStatus) {
      case 'open':
        statusColor = Colors.green;
        statusIcon = Icon(
          Icons.check_circle_outline,
          size: 16.sp,
          color: Colors.green,
        );
        break;
      case 'closed':
        statusColor = Colors.red;
        statusIcon = Icon(Icons.block, size: 16.sp, color: Colors.red);
        break;
      case 'waiting':
        statusColor = Colors.orange;
        statusIcon = Icon(
          Icons.hourglass_empty,
          size: 16.sp,
          color: Colors.orange,
        );
        break;
      case 'editing':
        statusColor = Colors.blueGrey;
        statusIcon = Icon(Icons.edit, size: 16.sp, color: Colors.blueGrey);
        break;
      default:
        statusColor = Colors.blue;
        statusIcon = Icon(
          Icons.info_outline,
          size: 16.sp,
          color: Colors.blue,
        );
    }

    String salaryText =
        job.salary != null
            ? "${(job.salary! / 1000000).toStringAsFixed(0)} triệu"
            : "Thỏa thuận";

    // Số ứng viên dựa vào danh sách JobApplication
    int applicantCount =
        widget.jobApplications
            .where((app) => app.idJobPost == job.idJobPost)
            .map((app) => app.idUser)
            .toSet()
            .length;

    // Random lượt xem từ 100-500 cho mỗi job (dựa vào idJobPost để ổn định)
    int viewCount =
        100 + (job.idJobPost.codeUnits.fold(0, (a, b) => a + b) % 401);

    return Container(
      margin: EdgeInsets.only(bottom: 16.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: Offset(0, 2.h),
          ),
        ],
      ),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => JobDetailScreen(job: job),
            ),
          );
        },
        borderRadius: BorderRadius.circular(16.r),
        child: Stack(
          children: [
          Padding(
            padding: EdgeInsets.only(top: 8.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: EdgeInsets.all(16.w),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            margin: EdgeInsets.only(top: 12.h),
                            padding: EdgeInsets.all(10.w),
                            decoration: BoxDecoration(
                              color: const Color(
                                0xFF3366FF,
                              ).withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12.r),
                            ),
                            child: Icon(
                              Icons.work_outline,
                              color: const Color(0xFF3366FF),
                              size: 24.sp,
                            ),
                          ),
                          SizedBox(width: 12.w),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SizedBox(height: 24.h),
                                Text(
                                  job.title,
                                  style: TextStyle(
                                    fontSize: 16.sp,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                SizedBox(height: 4.h),

                                SizedBox(height: 8.h),

                                // Trạng thái - lương
                              ],
                            ),
                          ),

                          // Nút more
                          PopupMenuButton<String>(
                            icon: Icon(
                              Icons.more_vert,
                              color: Colors.grey.shade700,
                              size: 24.sp,
                            ),
                            onSelected: (value) {
                              _handleMenuAction(value, job);
                            },
                            itemBuilder:
                                (
                                  BuildContext context,
                                ) => <PopupMenuEntry<String>>[
                                  PopupMenuItem<String>(
                                    value: 'edit',
                                    child: Row(
                                      children: [
                                        Icon(Icons.edit, size: 18.sp),
                                        SizedBox(width: 8.w),
                                        Text('Chỉnh sửa', style: TextStyle(fontSize: 14.sp)),
                                      ],
                                    ),
                                  ),
                                  PopupMenuItem<String>(
                                    value: 'status',
                                    child: Row(
                                      children: [
                                        Icon(Icons.swap_horiz, size: 18.sp),
                                        SizedBox(width: 8.w),
                                        Text('Thay đổi trạng thái', style: TextStyle(fontSize: 14.sp)),
                                      ],
                                    ),
                                  ),
                                  PopupMenuItem<String>(
                                    value: 'delete',
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.delete_outline,
                                          color: Colors.red,
                                          size: 18.sp,
                                        ),
                                        SizedBox(width: 8.w),
                                        Text(
                                          'Xóa',
                                          style: TextStyle(color: Colors.red, fontSize: 14.sp),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                            ),
                        ],
                      ),
                      SizedBox(height: 16.h),
                      // Ngày tháng
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: _buildInfoItem(
                              icon: Icons.calendar_today_outlined,
                              label: _formatDate(job.createdAt),
                            ),
                          ),
                          SizedBox(width: 12.w),
                          Expanded(
                            child: _buildInfoItem(
                              icon: Icons.event_busy_outlined,
                              label:
                                  job.applicationDeadline != null
                                      ? _formatDate(job.applicationDeadline!)
                                      : 'Không có hạn',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: EdgeInsets.only(
                    left: 16.w,
                    right: 16.w,
                    top: 0,
                    bottom: 0,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.location_on_outlined,
                        size: 14.sp,
                        color: Colors.grey.shade600,
                      ),
                      SizedBox(width: 4.w),
                      Expanded(
                        child: Text(
                          job.location,
                          style: TextStyle(
                            fontSize: 12.sp,
                            color: Colors.grey.shade600,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 12.h),
                Padding(
                  padding: EdgeInsets.only(
                    left: 16.w,
                    right: 16.w,
                    top: 0,
                    bottom: 16.h,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.access_time,
                        size: 14.sp,
                        color: Colors.grey.shade600,
                      ),
                      SizedBox(width: 4.w),
                      Text(
                        job.workType,
                        style: TextStyle(
                          fontSize: 12.sp,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: EdgeInsets.only(
                    left: 16.w,
                    right: 16.w,
                    top: 0,
                    bottom: 16.h,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.start,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Trạng thái
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 8.w,
                          vertical: 3.h,
                        ),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8.r),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            statusIcon,
                            SizedBox(width: 4.w),
                            Text(
                              statusText,
                              style: TextStyle(
                                color: statusColor,
                                fontSize: 12.sp,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(width: 10.w),
                      // Lương
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 8.w,
                          vertical: 3.h,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.orange.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8.r),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.payments_outlined,
                              size: 16.sp,
                              color: Colors.orange,
                            ),
                            SizedBox(width: 4.w),
                            Text(
                              salaryText,
                              style: TextStyle(
                                color: Colors.orange,
                                fontSize: 12.sp,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1.h),
                Padding(
                  padding: EdgeInsets.all(16.w),
                  child: Row(
                    children: [
                      Icon(
                        Icons.person_outline,
                        size: 16.sp,
                        color: Colors.grey.shade600,
                      ),
                      SizedBox(width: 4.w),
                      Text(
                        "$applicantCount ứng viên",
                        style: TextStyle(
                          fontSize: 13.sp,
                          color: Colors.grey.shade700,
                        ),
                      ),
                      SizedBox(width: 16.w),
                      Icon(
                        Icons.visibility_outlined,
                        size: 16.sp,
                        color: Colors.grey.shade600,
                      ),
                      SizedBox(width: 4.w),
                      Text(
                        "$viewCount lượt xem",
                        style: TextStyle(
                          fontSize: 13.sp,
                          color: Colors.grey.shade700,
                        ),
                      ),
                      // Icon button đã được thay thế bởi InkWell trên toàn bộ card
                      SizedBox(width: 40.w), // Giữ khoảng trống để cân bằng layout
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Nhãn "Gấp" ở góc trên bên trái
          if (job.isFeatured == 1)
            Positioned(
              top: 0,
              left: 0,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.red,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(16.r),
                    bottomRight: Radius.circular(12.r),
                  ),
                ),
                padding: EdgeInsets.symmetric(
                  horizontal: 12.w,
                  vertical: 4.h,
                ),
                child: Row(
                  children: [
                    Icon(Icons.priority_high, color: Colors.white, size: 14.sp),
                    SizedBox(width: 4.w),
                    Text(
                      "Gấp",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 13.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoItem({required IconData icon, required String label}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16.sp, color: Colors.grey.shade600),
        SizedBox(width: 4.w),
        Flexible(
          child: Text(
            label,
            style: TextStyle(fontSize: 13.sp, color: Colors.grey.shade700),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  String _formatDate(DateTime date) {
    return "${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}";
  }

  void _handleMenuAction(String action, JobPostingModel job) {
    switch (action) {
      case 'edit':
        _handleEditJob(job);
        break;
      case 'status':
        _handleChangeStatus(job);
        break;
      case 'delete':
        _handleDeleteJob(job);
        break;
    }
  }

  void _handleEditJob(JobPostingModel job) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => HrEditDetailPostJobScreen(
          jobPosting: job,
          onJobUpdated: () {
            // Refresh the list by popping back
            Navigator.pop(context);
            // Show success message
            if (mounted) {
              SnackbarApp.show(
                context,
                title: 'Thông báo',
                message: 'Đã cập nhật công việc thành công',
                backgroundColor: BackgroundColors.backgroundSuccessPrimary,
              );
            }
          },
        ),
      ),
    );
  }

  Future<void> _handleDeleteJob(JobPostingModel job) async {
    DialogUtils.showConfirmationDialog(
      context: context,
      title: 'Xác nhận xóa',
      message: 'Bạn có chắc chắn muốn xóa công việc "${job.title}"? Hành động này không thể hoàn tác.',
      icon: Icons.delete_outline,
      iconColor: Colors.red,
      confirmButtonColor: Colors.red,
      backgroundColor: BackgroundColors.backgroundErrorPrimary,
      onConfirm: () async {
        try {
          await _jobPostingService.deleteJobPosting(jobId: job.idJobPost);
          if (mounted) {
            // Xóa job khỏi danh sách local
            setState(() {
              _jobList.removeWhere((j) => j.idJobPost == job.idJobPost);
              _jobApplications.removeWhere((app) => app.idJobPost == job.idJobPost);
            });
            SnackbarApp.show(
              context,
              title: 'Thông báo',
              message: 'Đã xóa công việc thành công',
              backgroundColor: BackgroundColors.backgroundSuccessPrimary,
            );
          }
        } catch (e) {
          if (mounted) {
            SnackbarApp.show(
              context,
              title: 'Thông báo',
              message: 'Lỗi khi xóa công việc: ${e.toString()}',
              backgroundColor: BackgroundColors.backgroundErrorPrimary,
            );
          }
        }
      },
    );
  }

  Future<void> _handleChangeStatus(JobPostingModel job) async {
    final statusOptions = [
      {
        'value': 'open',
        'label': 'Đang tuyển',
        'color': Colors.green,
        'icon': Icons.check_circle_outline,
        'description': 'Công việc đang được tuyển dụng',
      },
      {
        'value': 'closed',
        'label': 'Đã đóng',
        'color': Colors.red,
        'icon': Icons.block,
        'description': 'Công việc đã kết thúc tuyển dụng',
      },
      {
        'value': 'waiting',
        'label': 'Chờ duyệt',
        'color': Colors.orange,
        'icon': Icons.hourglass_empty,
        'description': 'Công việc đang chờ được duyệt',
      },
      {
        'value': 'editing',
        'label': 'Chỉnh sửa',
        'color': Colors.blueGrey,
        'icon': Icons.edit,
        'description': 'Công việc đang được chỉnh sửa',
      },
    ];

    final selectedStatus = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(24.r),
            topRight: Radius.circular(24.r),
          ),
        ),
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle bar
            Container(
              margin: EdgeInsets.only(top: 12.h, bottom: 8.h),
              width: 40.w,
              height: 4.h,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2.r),
              ),
            ),
            // Title
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Thay đổi trạng thái',
                    style: TextStyle(
                      fontSize: 20.sp,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close, size: 24.sp),
                    onPressed: () => Navigator.pop(context),
                    padding: EdgeInsets.zero,
                    constraints: BoxConstraints(),
                  ),
                ],
              ),
            ),
            Divider(height: 1.h),
            // Status options
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                padding: EdgeInsets.symmetric(vertical: 8.h),
                itemCount: statusOptions.length,
                itemBuilder: (context, index) {
                  final status = statusOptions[index];
                  final isCurrentStatus = job.postStatus == status['value'];
                  final statusColor = status['color'] as Color;
                  final statusIcon = status['icon'] as IconData;
                  
                  return InkWell(
                    onTap: () => Navigator.pop(context, status['value'] as String),
                    child: Container(
                      margin: EdgeInsets.symmetric(horizontal: 16.w, vertical: 4.h),
                      padding: EdgeInsets.all(16.w),
                      decoration: BoxDecoration(
                        color: isCurrentStatus
                            ? statusColor.withValues(alpha: 0.1)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(12.r),
                        border: Border.all(
                          color: isCurrentStatus
                              ? statusColor
                              : Colors.grey.shade200,
                          width: isCurrentStatus ? 2 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: EdgeInsets.all(10.w),
                            decoration: BoxDecoration(
                              color: statusColor.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(10.r),
                            ),
                            child: Icon(
                              statusIcon,
                              color: statusColor,
                              size: 24.sp,
                            ),
                          ),
                          SizedBox(width: 16.w),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      status['label'] as String,
                                      style: TextStyle(
                                        fontSize: 16.sp,
                                        fontWeight: isCurrentStatus
                                            ? FontWeight.bold
                                            : FontWeight.w600,
                                        color: Colors.black87,
                                      ),
                                    ),
                                    if (isCurrentStatus) ...[
                                      SizedBox(width: 8.w),
                                      Container(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 8.w,
                                          vertical: 2.h,
                                        ),
                                        decoration: BoxDecoration(
                                          color: statusColor,
                                          borderRadius: BorderRadius.circular(8.r),
                                        ),
                                        child: Text(
                                          'Hiện tại',
                                          style: TextStyle(
                                            fontSize: 11.sp,
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                SizedBox(height: 4.h),
                                Text(
                                  status['description'] as String,
                                  style: TextStyle(
                                    fontSize: 12.sp,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (isCurrentStatus)
                            Icon(
                              Icons.check_circle,
                              color: statusColor,
                              size: 24.sp,
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            SizedBox(height: 8.h),
          ],
        ),
      ),
    );

    if (selectedStatus != null && selectedStatus != job.postStatus && mounted) {
      try {
        await _jobPostingService.updateJobPostingStatus(
          jobId: job.idJobPost,
          newStatus: selectedStatus,
        );
        if (mounted) {
          // Cập nhật trạng thái trong danh sách local
          setState(() {
            final index = _jobList.indexWhere((j) => j.idJobPost == job.idJobPost);
            if (index != -1) {
              final oldJob = _jobList[index];
              _jobList[index] = JobPostingModel(
                idJobPost: oldJob.idJobPost,
                title: oldJob.title,
                description: oldJob.description,
                requirements: oldJob.requirements,
                location: oldJob.location,
                latitude: oldJob.latitude,
                longitude: oldJob.longitude,
                salary: oldJob.salary,
                workType: oldJob.workType,
                experienceLevel: oldJob.experienceLevel,
                idCompany: oldJob.idCompany,
                applicationDeadline: oldJob.applicationDeadline,
                benefits: oldJob.benefits,
                createdAt: oldJob.createdAt,
                updatedAt: oldJob.updatedAt,
                postStatus: selectedStatus,
                isFeatured: oldJob.isFeatured,
                company: oldJob.company,
                idCategory: oldJob.idCategory,
                jobCategory: oldJob.jobCategory,
                urgencyLevel: oldJob.urgencyLevel,
                workSchedule: oldJob.workSchedule,
                minHoursPerWeek: oldJob.minHoursPerWeek,
                maxHoursPerWeek: oldJob.maxHoursPerWeek,
                workDaysPerWeek: oldJob.workDaysPerWeek,
                projectDuration: oldJob.projectDuration,
                seasonalStartDate: oldJob.seasonalStartDate,
                seasonalEndDate: oldJob.seasonalEndDate,
                hourlyRate: oldJob.hourlyRate,
                dailyRate: oldJob.dailyRate,
                projectBudget: oldJob.projectBudget,
                isSeasonal: oldJob.isSeasonal,
                isUrgent: oldJob.isUrgent,
                category: oldJob.category,
                workSchedules: oldJob.workSchedules,
                skills: oldJob.skills,
                matchScore: oldJob.matchScore,
                matchReason: oldJob.matchReason,
                matchedSkills: oldJob.matchedSkills,
                distanceKm: oldJob.distanceKm,
              );
            }
          });
          SnackbarApp.show(
            context,
            title: 'Thông báo',
            message: 'Đã thay đổi trạng thái thành công',
            backgroundColor: BackgroundColors.backgroundSuccessPrimary,
          );
        }
      } catch (e) {
        if (mounted) {
          SnackbarApp.show(
            context,
            title: 'Thông báo',
            message: 'Lỗi khi thay đổi trạng thái: ${e.toString()}',
            backgroundColor: BackgroundColors.backgroundErrorPrimary,
          );
        }
      }
    }
  }
}

class _StatFilterItem {
  final String label;
  final int count;
  final IconData icon;
  final Color color;
  final String filter;
  _StatFilterItem({
    required this.label,
    required this.count,
    required this.icon,
    required this.color,
    required this.filter,
  });
}
