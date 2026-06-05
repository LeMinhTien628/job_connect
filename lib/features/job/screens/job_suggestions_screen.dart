import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:job_connect/config/constant/app_colors.dart';
import 'package:job_connect/config/utils/snackbar_app.dart';
import 'package:job_connect/config/widgets/background_empty_state.dart';
import 'package:job_connect/config/widgets/custom_app_bar_title_large.dart';
import 'package:job_connect/features/home/model/job_saved_model.dart';
import 'package:job_connect/features/home/view_model/job_saved_view_model.dart';
import 'package:job_connect/features/job/model/job_posting_model.dart';
import 'package:job_connect/features/job/view_model/job_posting_view_model.dart';
import 'package:job_connect/features/job/widgets/job_suggestions/job_suggestions_shimmer.dart';
import 'package:job_connect/features/search/widgets/search_job_item_card.dart';
import 'package:provider/provider.dart';

class JobSuggestionsPage extends StatefulWidget {
  final String idUser;

  const JobSuggestionsPage({
    super.key,
    required this.idUser,
  });

  @override
  State<JobSuggestionsPage> createState() => _JobSuggestionsPageState();
}

class _JobSuggestionsPageState extends State<JobSuggestionsPage> {
  String? _selectedLocation;
  final List<String> _locationOptions = [
    'Tất cả',
    'Hà Nội',
    'TP. Hồ Chí Minh',
    'Đà Nẵng',
    'Hải Phòng',
    'Cần Thơ',
  ];

  @override
  void initState() {
    super.initState();
    _selectedLocation = 'Tất cả';
    _loadData();
  }

  Future<void> _loadData() async {
    final jobVM = context.read<JobPostingViewModel>();
    final savedVM = context.read<JobSavedViewModel>();

    // Load dữ liệu song song
    await Future.wait([
      jobVM.fetchAllJobPostings(),
      if (widget.idUser.isNotEmpty) savedVM.fetchSavedJobsByUser(widget.idUser),
    ]);
  }

  Future<void> _onRefresh() async {
    await _loadData();
  }

  void _applyLocationFilter(String? location) {
    setState(() {
      _selectedLocation = location;
    });
  }

  List<JobPostingModel> _getFilteredJobs(JobPostingViewModel jobVM) {
    final allJobs = jobVM.jobPostings;
    
    if (_selectedLocation == null || _selectedLocation == 'Tất cả') {
      return allJobs;
    }

    return allJobs.where((job) {
      final jobLocation = job.location.toLowerCase();
      final selectedLocation = _selectedLocation!.toLowerCase();
      return jobLocation.contains(selectedLocation);
    }).toList();
  }

  bool _isJobSaved(String jobId, JobSavedViewModel savedVM) {
    return savedVM.savedJobs.any(
      (saved) => saved.idJobPost == jobId && saved.idUser == widget.idUser,
    );
  }

  Future<void> _onSaveJob(String jobId, bool isSaved) async {
    final savedVM = context.read<JobSavedViewModel>();
    
    if (isSaved) {
      await savedVM.deleteSavedJob(jobId, widget.idUser);
      if (mounted) {
        SnackbarApp.show(
          context,
          title: 'Thành công',
          message: 'Đã bỏ lưu công việc',
          backgroundColor: BackgroundColors.backgroundInfoPrimary,
        );
      }
    } else {
      final jobToSave = JobSavedModel(
        idJobPost: jobId,
        idUser: widget.idUser,
      );
      await savedVM.saveJob(jobToSave);
      if (mounted) {
        SnackbarApp.show(
          context,
          title: 'Thành công',
          message: 'Đã lưu công việc',
          backgroundColor: BackgroundColors.backgroundSuccessPrimary,
        );
      }
    }
  }

  void _showLocationFilter() {
    final theme = Theme.of(context);
    
    showModalBottomSheet(
      context: context,
      backgroundColor: theme.cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter modalSetState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: SingleChildScrollView(
                child: Container(
                  padding: EdgeInsets.symmetric(vertical: 10.h, horizontal: 20.w),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Handle bar
                      Center(
                        child: Container(
                          width: 40.w,
                          height: 4.h,
                          margin: EdgeInsets.only(bottom: 16.h),
                          decoration: BoxDecoration(
                            color: theme.dividerColor,
                            borderRadius: BorderRadius.circular(2.r),
                          ),
                        ),
                      ),
                      Text(
                        'Lọc theo địa điểm',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 24.h),
                      Wrap(
                        spacing: 12.w,
                        runSpacing: 12.h,
                        children: _locationOptions.map((location) {
                          final isSelected = _selectedLocation == location;
                          return ChoiceChip(
                            label: Text(location),
                            selected: isSelected,
                            onSelected: (selected) {
                              if (selected) {
                                modalSetState(() {
                                  _selectedLocation = location;
                                });
                                _applyLocationFilter(location);
                                Navigator.pop(context);
                              }
                            },
                            selectedColor: theme.colorScheme.primary.withValues(alpha: 0.15),
                            backgroundColor: theme.colorScheme.surface,
                            labelStyle: theme.textTheme.bodyMedium?.copyWith(
                              color: isSelected
                                  ? theme.colorScheme.primary
                                  : theme.colorScheme.onSurface,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20.r),
                              side: BorderSide(
                                color: isSelected
                                    ? theme.colorScheme.primary
                                    : theme.dividerColor,
                              ),
                            ),
                            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
                          );
                        }).toList(),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text('Đóng'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final jobVM = context.watch<JobPostingViewModel>();
    final savedVM = context.watch<JobSavedViewModel>();

    final filteredJobs = _getFilteredJobs(jobVM);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: CustomAppbarTitleLarge(
        title: 'Việc làm gợi ý',
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list_rounded),
            onPressed: _showLocationFilter,
            tooltip: 'Lọc theo địa điểm',
          ),
        ],
      ),
      body: jobVM.isLoading
          ? const JobSuggestionsShimmer()
          : RefreshIndicator(
              onRefresh: _onRefresh,
              child: filteredJobs.isEmpty
                  ? BackgroundEmptyState(
                      isLoading: false,
                      iconData: Icons.work_outline_rounded,
                      title: 'Không có công việc phù hợp',
                      subTitle: _selectedLocation == 'Tất cả'
                          ? 'Chưa có công việc nào được gợi ý. Vui lòng thử lại sau.'
                          : 'Không có công việc nào tại $_selectedLocation. Hãy thử chọn địa điểm khác.',
                      onRefresh: _onRefresh,
                    )
                  : CustomScrollView(
                      slivers: [
                        // Info bar
                        SliverToBoxAdapter(
                          child: Container(
                            margin: EdgeInsets.all(16.w),
                            padding: EdgeInsets.all(16.w),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  theme.colorScheme.primary.withValues(alpha: 0.1),
                                  theme.colorScheme.primary.withValues(alpha: 0.05),
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(16.r),
                              border: Border.all(
                                color: theme.colorScheme.primary.withValues(alpha: 0.2),
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: EdgeInsets.all(10.w),
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.primary.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(12.r),
                                  ),
                                  child: Icon(
                                    Icons.insights_rounded,
                                    color: theme.colorScheme.primary,
                                    size: 24.sp,
                                  ),
                                ),
                                SizedBox(width: 16.w),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Đã tìm thấy ${filteredJobs.length} công việc',
                                        style: theme.textTheme.titleMedium?.copyWith(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      SizedBox(height: 4.h),
                                      Text(
                                        _selectedLocation == 'Tất cả'
                                            ? 'Dựa trên kỹ năng và kinh nghiệm trong CV của bạn'
                                            : 'Tại $_selectedLocation',
                                        style: theme.textTheme.bodySmall?.copyWith(
                                          color: theme.hintColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
      
                        // Job list
                        SliverPadding(
                          padding: EdgeInsets.symmetric(horizontal: 16.w),
                          sliver: SliverList(
                            delegate: SliverChildBuilderDelegate(
                              (context, index) {
                                final job = filteredJobs[index];
                                final isSaved = widget.idUser.isNotEmpty
                                    ? _isJobSaved(job.idJobPost, savedVM)
                                    : false;
      
                                return SearchJobItemCard(
                                  job: job,
                                  isSaved: isSaved,
                                  idUser: widget.idUser,
                                  onSaveJob: _onSaveJob,
                                  onRefresh: _onRefresh,
                                );
                              },
                              childCount: filteredJobs.length,
                            ),
                          ),
                        ),
                        SliverToBoxAdapter(
                          child: SizedBox(height: 16.h),
                        ),
                      ],
                    ),
            ),
    );
  }
}
