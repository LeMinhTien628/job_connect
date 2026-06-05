import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:job_connect/config/constant/app_images.dart';
import 'package:job_connect/config/widgets/background_empty_state.dart';
import 'package:job_connect/features/job/model/job_posting_model.dart';
import 'package:job_connect/features/job/view_model/job_posting_view_model.dart';
import 'package:job_connect/features/mini_social/widgets/job_board/carousel_job_board.dart';
import 'package:job_connect/features/mini_social/widgets/job_board/dot_in_dicator.dart';
import 'package:job_connect/features/mini_social/widgets/job_board/job_board_shimmer.dart';
import 'package:job_connect/features/mini_social/widgets/job_board/title_section.dart';
import 'package:job_connect/features/mini_social/widgets/job_board/top_header.dart';
import 'package:provider/provider.dart';

class SocialJobBoardPage extends StatefulWidget {
  final String idUser;
  const SocialJobBoardPage({super.key, required this.idUser});

  @override
  State<SocialJobBoardPage> createState() => _SocialJobBoardPageState();
}

class _SocialJobBoardPageState extends State<SocialJobBoardPage> {
  int _currentIndex = 0;
  String? _selectedWorkType;

  late JobPostingViewModel _jobPostingViewModel;
  List<JobPostingModel> _allJobs = [];

  @override
  void initState() {
    super.initState();
    _jobPostingViewModel = context.read<JobPostingViewModel>();
    _selectedWorkType = 'Tất cả';
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _jobPostingViewModel.fetchJobPostingsExcludeFullTime();
      _allJobs = List.from(_jobPostingViewModel.jobPostings);
    });
  }

  List<JobPostingModel> _getFilteredJobs() {
    if (_selectedWorkType == null || _selectedWorkType == 'Tất cả') {
      return _allJobs;
    }
    return _allJobs.where((job) {
      final jobWorkType = job.workType.toLowerCase();
      final selectedWorkType = _selectedWorkType!.toLowerCase();
      return jobWorkType.contains(selectedWorkType) || 
             selectedWorkType.contains(jobWorkType);
    }).toList();
  }

  void _onGoToDetailJob(String idUser, JobPostingModel job) {
    context.push('/job/detail', extra: {"idUser": idUser, "jobPosting": job});
  }

  void _onGoToApplyJob(String idUser, JobPostingModel job) {
    context.push('/job/apply', extra: {
      'jobId': job.idJobPost,
      'jobTitle': job.title,
      'companyName': job.company?.companyName ?? '',
      'idUser': idUser,
    });
  }

  @override
  Widget build(BuildContext context) {
    final jobVM = context.watch<JobPostingViewModel>();
    final jobList = _getFilteredJobs();
    
    // Cập nhật _allJobs khi có thay đổi
    if (_allJobs.length != jobVM.jobPostings.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() {
            _allJobs = List.from(jobVM.jobPostings);
          });
        }
      });
    }

    return Scaffold(
      body: SafeArea(
        child: jobVM.isLoading
            ? const JobBoardShimmer()
            : RefreshIndicator(
                onRefresh: () async {
                  await jobVM.fetchJobPostingsExcludeFullTime();
                  setState(() {
                    _allJobs = List.from(jobVM.jobPostings);
                  });
                },
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.symmetric(horizontal: 0.w, vertical: 12.h),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      /// HEADER
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16.w),
                        child: TopHeader(
                          backIconColor: Colors.black,
                          settingsIconColor: Colors.blue,
                          titleColor: Colors.black87,
                          subtitleColor: Colors.grey,
                          onBack: () => context.pop(),
                          onSettings: () {},
                        ),
                      ),
                      SizedBox(height: 18.h),

                      /// LỌC THEO LOẠI HÌNH CÔNG VIỆC
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16.w),
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              'Tất cả',
                              'Part-time',
                              'Freelancer',
                              'Remote',
                              'Internship',
                              'Contract',
                              'Hourly',
                              'Daily',
                              'Seasonal',
                              'Project-based',
                              'Event',
                              'On-demand',
                            ].map((workType) {
                              final isSelected = _selectedWorkType == workType;
                              return Padding(
                                padding: EdgeInsets.only(right: 8.w),
                                child: ChoiceChip(
                                  label: Text(workType),
                                  selected: isSelected,
                                  onSelected: (selected) {
                                    if (selected) {
                                      setState(() {
                                        _selectedWorkType = workType;
                                        _currentIndex = 0;
                                      });
                                    }
                                  },
                                  selectedColor: Colors.blue,
                                  backgroundColor: Colors.blue.withValues(alpha: 0.2),
                                  labelStyle: TextStyle(
                                    color: isSelected ? Colors.white : Colors.blue,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14.sp,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(50.r),
                                    side: BorderSide(
                                      color: isSelected ? Colors.blue : Colors.blue.withValues(alpha: 0.5),
                                    ),
                                  ),
                                  padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ),

                      SizedBox(height: 24.h),

                      /// EMPTY STATE
                      if (jobList.isEmpty) ...[
                        BackgroundEmptyState(
                          isSearching: false,
                          onRefresh: jobVM.fetchAllJobPostings,
                          title: "không có tin tuyển dụng cho lựa chọn này",
                          iconData: Icons.work_off,
                        ),
                      ] else ...[
                        /// CAROUSEL
                        CarouselJobBoard(
                          posters: jobList
                              .map((job) => job.company?.logoCompany ?? AppImages.logoApp)
                              .toList(),
                          onPageChanged: (index) => setState(() => _currentIndex = index),
                          onCardTap: (index) {
                            if (index >= 0 && index < jobList.length) {
                              _onGoToDetailJob(widget.idUser, jobList[index]);
                            }
                          },
                        ),

                        SizedBox(height: 12.h),

                        /// DOT INDICATOR
                        DotIndicator(
                          currentIndex: _currentIndex,
                          total: jobList.length,
                        ),

                        SizedBox(height: 18.h),

                        /// JOB DETAIL SECTION
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 16.w),
                          child: Builder(
                            builder: (_) {
                              final job = jobList[_currentIndex];
                              final badges = [
                                if (job.company?.companyName != null)
                                  job.company!.companyName,
                                job.experienceLevel,
                                job.location,
                                job.workType,
                                if (job.salary != null) job.salary.toString(),
                              ];

                              return TitleSection(
                                title: job.title,
                                subtitle: job.category?.categoryName ?? 'Chưa phân loại',
                                decription: job.description,
                                badges: badges,
                                onApply: () => _onGoToApplyJob(widget.idUser, job),
                                onDetail: () => _onGoToDetailJob(widget.idUser, job),
                              );
                            },
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}
