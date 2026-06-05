import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:job_connect/config/constant/app_colors.dart';
import 'package:job_connect/config/utils/image_url.dart';
import 'package:job_connect/config/utils/snackbar_app.dart';
import 'package:job_connect/features/profile/model/candidate_info_model.dart';
import 'package:job_connect/features/profile/model/user_model.dart';
import 'package:job_connect/features/profile/service/candidate_info_service.dart';
import 'package:job_connect/features/profile/service/user_service.dart';
import '../../../services/save_candidate_service.dart';
import '../../candidate/screens/detail_candidate_of_hr.dart';

class HrSavedCandidatesScreen extends StatefulWidget {
  final List<String> savedCandidateIds;
  final String recruiterId;

  const HrSavedCandidatesScreen({
    super.key,
    required this.savedCandidateIds,
    required this.recruiterId,
  });

  @override
  State<HrSavedCandidatesScreen> createState() => _HrSavedCandidatesScreenState();
}

class _HrSavedCandidatesScreenState extends State<HrSavedCandidatesScreen> {
  // Khởi tạo service
  final CandidateInfoService candidateInfoService = CandidateInfoService();
  final UserService accountService = UserService();
  final SaveCandidateService saveCandidateService = SaveCandidateService();
  List<CandidateInfoModel> savedCandidates = [];
  List<UserModel> savedUsers = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    loadSavedCandidates();
  }

  Future<void> loadSavedCandidates({bool forceReload = false}) async {
    // Không reload nếu đã có dữ liệu và không bắt buộc reload
    if (!forceReload && savedCandidates.isNotEmpty && savedUsers.isNotEmpty) {
      return;
    }
    if (_isLoading) return;
    setState(() => _isLoading = true);
    try {
      List<CandidateInfoModel> tempCandidates = [];
      List<UserModel> tempUsers = [];

      // Tối ưu: Load song song thay vì tuần tự
      final futures = widget.savedCandidateIds.map((candidateId) async {
        try {
          final candidate = await candidateInfoService.getCandidateById(id: candidateId);
          final account = await accountService.getUserById(id: candidate.idUser);
          return <String, dynamic>{'candidate': candidate, 'account': account};
        } catch (e) {
          debugPrint('Lỗi khi load candidate $candidateId: $e');
          return null;
        }
      }).toList();

      final results = await Future.wait(futures);
      for (var result in results) {
        if (result != null) {
          tempCandidates.add(result['candidate'] as CandidateInfoModel);
          tempUsers.add(result['account'] as UserModel);
        }
      }

      if (mounted) {
        setState(() {
          savedCandidates = tempCandidates;
          savedUsers = tempUsers;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        SnackbarApp.show(
          context,
          title: 'Thông báo',
          message: 'Lỗi khi tải danh sách ứng viên đã lưu: $e',
          backgroundColor: BackgroundColors.backgroundErrorPrimary,
        );
      }
    }
  }

  Future<void> _removeCandidate(CandidateInfoModel candidate) async {
    try {
      final accountIndex = savedUsers.indexWhere((u) => u.idUser == candidate.idUser);
      if (accountIndex == -1) {
        if (mounted) {
          SnackbarApp.show(
            context,
            title: 'Thông báo',
            message: 'Không tìm thấy thông tin ứng viên',
            backgroundColor: BackgroundColors.backgroundErrorPrimary,
          );
        }
        return;
      }
      final account = savedUsers[accountIndex];
      
      await saveCandidateService.deleteCandidate(
        recruiterId: widget.recruiterId,
        candidateId: candidate.idUser,
      );
      
      if (mounted) {
        setState(() {
          final index = savedCandidates.indexWhere((c) => c.idUser == candidate.idUser);
          if (index != -1) {
            savedCandidates.removeAt(index);
            savedUsers.removeAt(index);
          }
        });
        
        SnackbarApp.show(
          context,
          title: 'Thông báo',
          message: 'Đã xóa ứng viên ${account.userName} khỏi danh sách lưu.',
          backgroundColor: BackgroundColors.backgroundSuccessPrimary,
        );
      }
    } catch (e) {
      if (mounted) {
        SnackbarApp.show(
          context,
          title: 'Thông báo',
          message: 'Lỗi khi xóa ứng viên: $e',
          backgroundColor: BackgroundColors.backgroundErrorPrimary,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: Icon(Icons.arrow_back_ios_new, color: Colors.black87, size: 20.sp),
        ),
        automaticallyImplyLeading: false,
        elevation: 0,
        backgroundColor: Colors.white,
        title: Text(
          'Danh sách ứng viên đã lưu',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 20.sp,
            color: Colors.black87,
          ),
        ),
        centerTitle: false,
      ),
      body: RefreshIndicator(
        onRefresh: () => loadSavedCandidates(forceReload: true),
        color: Theme.of(context).primaryColor,
        child: _isLoading
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(
                      color: Theme.of(context).primaryColor,
                    ),
                    SizedBox(height: 16.h),
                    Text(
                      'Đang tải dữ liệu...',
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 14.sp,
                      ),
                    ),
                  ],
                ),
              )
            : savedCandidates.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.bookmark_outline,
                          size: 80.sp,
                          color: Colors.grey[400],
                        ),
                        SizedBox(height: 16.h),
                        Text(
                          'Chưa có ứng viên nào được lưu',
                          style: TextStyle(
                            fontSize: 16.sp,
                            color: Colors.grey[600],
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        SizedBox(height: 8.h),
                        Text(
                          'Ứng viên bạn lưu sẽ hiển thị ở đây',
                          style: TextStyle(
                            fontSize: 14.sp,
                            color: Colors.grey[500],
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: EdgeInsets.all(16.w),
                    itemCount: savedCandidates.length,
                    itemBuilder: (context, index) {
                      final candidate = savedCandidates[index];
                      final account = savedUsers[index];
                      return _buildCandidateCard(candidate, account);
                    },
                  ),
      ),
    );
  }

  Widget _buildCandidateCard(CandidateInfoModel candidate, UserModel account) {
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
            spreadRadius: 1,
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(16.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  children: [
                    CircleAvatar(
                      radius: 32.r,
                      backgroundColor: Colors.grey[200],
                      backgroundImage: ImageUtils.getImageProvider(account.avatarUrl),
                    ),
                    if (account.accountStatus == 'active')
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Container(
                          width: 12.w,
                          height: 12.h,
                          decoration: BoxDecoration(
                            color: Colors.green,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white,
                              width: 2,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                SizedBox(width: 16.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              account.userName,
                              style: TextStyle(
                                fontSize: 18.sp,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (candidate.ratingScore != null)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.star,
                                  color: Colors.amber,
                                  size: 16.sp,
                                ),
                                SizedBox(width: 2.w),
                                Text(
                                  candidate.ratingScore!.toStringAsFixed(1),
                                  style: TextStyle(
                                    fontSize: 14.sp,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black87,
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                      SizedBox(height: 6.h),
                      Text(
                        candidate.workPosition ?? 'Chưa xác định',
                        style: TextStyle(
                          fontSize: 15.sp,
                          color: Colors.blue,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      SizedBox(height: 6.h),
                      Row(
                        children: [
                          Icon(
                            Icons.location_on_outlined,
                            size: 14.sp,
                            color: Colors.grey[600],
                          ),
                          SizedBox(width: 4.w),
                          Expanded(
                            child: Text(
                              account.address ?? '---',
                              style: TextStyle(
                                fontSize: 13.sp,
                                color: Colors.grey[600],
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: 12.h),
            Wrap(
              spacing: 8.w,
              runSpacing: 8.h,
              children: (candidate.skills?.split(',') ?? []).isNotEmpty
                  ? candidate.skills!.split(',').take(5).map((skill) {
                      return Container(
                        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
                        decoration: BoxDecoration(
                          color: Colors.blue.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20.r),
                        ),
                        child: Text(
                          skill.trim(),
                          style: TextStyle(
                            color: Colors.blue,
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      );
                    }).toList()
                  : [
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
                        decoration: BoxDecoration(
                          color: Colors.grey.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20.r),
                        ),
                        child: Text(
                          'Chưa có kỹ năng',
                          style: TextStyle(
                            color: Colors.grey,
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
            ),
            SizedBox(height: 16.h),
            Divider(height: 1.h, color: Colors.grey[300]),
            SizedBox(height: 12.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: Icon(
                      Icons.visibility_outlined,
                      size: 18.sp,
                      color: Colors.blue,
                    ),
                    label: Text(
                      'Xem chi tiết',
                      style: TextStyle(
                        color: Colors.blue,
                        fontSize: 13.sp,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: Colors.blue),
                      padding: EdgeInsets.symmetric(vertical: 10.h),
                    ),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => CandidateDetailScreen(
                            candidate: candidate,
                            account: account,
                          ),
                        ),
                      );
                    },
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: OutlinedButton.icon(
                    icon: Icon(
                      Icons.delete_outline,
                      size: 18.sp,
                      color: Colors.red,
                    ),
                    label: Text(
                      'Xóa',
                      style: TextStyle(
                        color: Colors.red,
                        fontSize: 13.sp,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: Colors.red),
                      padding: EdgeInsets.symmetric(vertical: 10.h),
                    ),
                    onPressed: () => _removeCandidate(candidate),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}