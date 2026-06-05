import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:job_connect/config/constant/app_colors.dart';
import 'package:job_connect/config/utils/image_url.dart';
import 'package:job_connect/config/utils/snackbar_app.dart';
import 'package:job_connect/model/save_candidate_model.dart';
import 'package:job_connect/features/profile/model/candidate_info_model.dart';
import 'package:job_connect/features/profile/model/user_model.dart';
import 'package:job_connect/recruiter_app/services/save_candidate_service.dart';

class CandidateDetailScreen extends StatefulWidget {
  final CandidateInfoModel candidate;
  final UserModel account;

  const CandidateDetailScreen({
    super.key,
    required this.candidate,
    required this.account,
  });

  @override
  State<CandidateDetailScreen> createState() => _CandidateDetailScreenState();
}

class _CandidateDetailScreenState extends State<CandidateDetailScreen> {
  final SaveCandidateService saveCandidateService = SaveCandidateService();
  List<String> savedCandidateIds = [];

  @override
  void initState() {
    super.initState();
    _loadSavedIds();
  }

  List<String> _parseSkills(String? skills) {
    if (skills == null || skills.trim().isEmpty) return [];
    return skills.split(',').map((s) => s.trim()).toList();
  }

  Future<void> _loadSavedIds() async {
    try {
      final list = await saveCandidateService.getSavedCandidates(recruiterId: widget.account.idUser);
      setState(() {
        savedCandidateIds = list.map((s) => s.idUserCandidate).toList();
      });
    } catch (e) {
      if (mounted) {
        SnackbarApp.show(
          context,
          title: 'Thông báo',
          message: 'Lỗi khi tải danh sách đã lưu: $e',
          backgroundColor: BackgroundColors.backgroundErrorPrimary,
        );
      }
    }
  }

  bool isCandidateSaved(String idUser) => savedCandidateIds.contains(idUser);

  void toggleSaveCandidate(CandidateInfoModel c) async {
    final id = c.idUser;
    final name = widget.account.userName;
    try {
      if (isCandidateSaved(id)) {
        await saveCandidateService.deleteCandidate(recruiterId:  widget.account.idUser,candidateId: id);
        setState(() => savedCandidateIds.remove(id));
        if (mounted) {
          SnackbarApp.show(
            context,
            title: 'Thông báo',
            message: 'Đã bỏ lưu $name',
            backgroundColor: BackgroundColors.backgroundSuccessPrimary,
          );
        }
      } else {
        final item = SaveCandidateModel(
          idUserRecruiter: widget.account.idUser,
          idUserCandidate: id,
          savedAt: DateTime.now(),
          note: 'Ứng viên tiềm năng',
        );
        await saveCandidateService.saveCandidate(data: item);
        setState(() => savedCandidateIds.add(id));
        if (mounted) {
          SnackbarApp.show(
            context,
            title: 'Thông báo',
            message: 'Đã lưu $name',
            backgroundColor: BackgroundColors.backgroundSuccessPrimary,
          );
        }
      }
    } catch (e) {
      if (mounted) {
        SnackbarApp.show(
          context,
          title: 'Thông báo',
          message: 'Lỗi khi lưu/bỏ lưu: $e',
          backgroundColor: BackgroundColors.backgroundErrorPrimary,
        );
      }
    }
  }

  String amendsLocations(String location) {
    if (location == "TP. Hồ Chí Minh") return "TP.HCM";
    return location;
  }

  @override
  Widget build(BuildContext context) {
    final skillList = _parseSkills(widget.candidate.skills);
    final account = widget.account;
    final candidate = widget.candidate;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 200.h,
            pinned: true,
            elevation: 0,
            backgroundColor: const Color(0xFF1A237E),
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      const Color(0xFF1A237E),
                      const Color(0xFF283593),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: SafeArea(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(height: 40.h),
                        Stack(
                          alignment: Alignment.bottomRight,
                          children: [
                            Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.2),
                                    blurRadius: 20,
                                    spreadRadius: 2,
                                  ),
                                ],
                              ),
                              child: CircleAvatar(
                                radius: 50.r,
                                backgroundImage: account.avatarUrl != null 
                                  ? ImageUtils.getImageProvider(account.avatarUrl!) 
                                  : null,
                                backgroundColor: Colors.white.withValues(alpha: 0.2),
                                child: account.avatarUrl == null
                                    ? Icon(Icons.person, size: 50.sp, color: Colors.white)
                                    : null,
                              ),
                            ),
                            if (account.accountStatus == 'active')
                              Positioned(
                                bottom: 2.h,
                                right: 2.w,
                                child: Container(
                                  width: 16.w,
                                  height: 16.h,
                                  decoration: BoxDecoration(
                                    color: Colors.green,
                                    shape: BoxShape.circle,
                                    border: Border.all(color: Colors.white, width: 2),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        SizedBox(height: 12.h),
                        Text(
                          account.userName,
                          style: TextStyle(
                            fontSize: 20.sp,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        SizedBox(height: 4.h),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.work_outline, size: 16.sp, color: Colors.white.withValues(alpha: 0.9)),
                            SizedBox(width: 4.w),
                            Text(
                              candidate.workPosition ?? 'Chưa xác định',
                              style: TextStyle(
                                fontSize: 14.sp,
                                color: Colors.white.withValues(alpha: 0.9),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            leading: IconButton(
              icon: Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20.sp),
              onPressed: () => context.pop(),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(20.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _infoSection(
                    title: 'Thông tin liên hệ',
                    icon: Icons.contact_mail_outlined,
                    color: Colors.blue,
                    widgets: [
                      _infoRow(Icons.email_outlined, 'Email', account.email),
                      if (account.phoneNumber != null) ...[
                        SizedBox(height: 12.h),
                        _infoRow(Icons.phone_outlined, 'Số điện thoại', account.phoneNumber!),
                      ],
                      SizedBox(height: 12.h),
                      _infoRow(Icons.location_on_outlined, 'Địa chỉ', account.address ?? 'Chưa cập nhật'),
                    ],
                  ),
                  SizedBox(height: 16.h),
                  _infoSection(
                    title: 'Chi tiết ứng viên',
                    icon: Icons.person_outline,
                    color: Colors.orange,
                    widgets: [
                      _infoRow(Icons.work_outline, 'Kinh nghiệm', '${candidate.experienceYears ?? 0} năm'),
                      SizedBox(height: 12.h),
                      _infoRow(Icons.school_outlined, 'Đại học', candidate.universityName ?? 'Chưa cập nhật'),
                      SizedBox(height: 12.h),
                      _infoRow(Icons.grade_outlined, 'Trình độ', candidate.educationLevel ?? 'Chưa cập nhật'),
                      SizedBox(height: 12.h),
                      _infoRow(
                        Icons.star_outlined,
                        'Đánh giá',
                        candidate.ratingScore != null
                            ? '${candidate.ratingScore!.toStringAsFixed(1)} / 5.0'
                            : 'Chưa có đánh giá',
                        showRating: candidate.ratingScore != null,
                      ),
                    ],
                  ),
                  SizedBox(height: 16.h),
                  _buildSkillsSection(skillList),
                  SizedBox(height: 24.h),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          icon: Icon(Icons.message_outlined, color: Colors.white, size: 20.sp),
                          label: Text(
                            'Liên hệ',
                            style: TextStyle(color: Colors.white, fontSize: 15.sp, fontWeight: FontWeight.w600),
                          ),
                          onPressed: () {},
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF1A237E),
                            padding: EdgeInsets.symmetric(vertical: 14.h),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
                            elevation: 2,
                          ),
                        ),
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: Icon(
                            isCandidateSaved(candidate.idUser)
                                ? Icons.bookmark
                                : Icons.bookmark_outline,
                            size: 20.sp,
                            color: Colors.blue,
                          ),
                          label: Text(
                            isCandidateSaved(candidate.idUser) ? 'Đã lưu' : 'Lưu',
                            style: TextStyle(color: Colors.blue, fontSize: 15.sp, fontWeight: FontWeight.w600),
                          ),
                          onPressed: () => toggleSaveCandidate(candidate),
                          style: OutlinedButton.styleFrom(
                            padding: EdgeInsets.symmetric(vertical: 14.h),
                            side: BorderSide(color: Colors.blue, width: 1.5),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 20.h),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoSection({
    required String title,
    required IconData icon,
    required Color color,
    required List<Widget> widgets,
  }) {
    return Container(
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: EdgeInsets.all(16.w),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(16.r),
                topRight: Radius.circular(16.r),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: EdgeInsets.all(8.w),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  child: Icon(icon, size: 20.sp, color: color),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 18.sp,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF1A237E),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.all(16.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: widgets,
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value, {bool showRating = false}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18.sp, color: Colors.grey[600]),
        SizedBox(width: 12.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.sp,
                  color: Colors.grey[600],
                  fontWeight: FontWeight.w500,
                ),
              ),
              SizedBox(height: 4.h),
              Row(
                children: [
                  if (showRating)
                    ...List.generate(5, (index) {
                      final rating = widget.candidate.ratingScore ?? 0.0;
                      return Icon(
                        index < rating.round()
                            ? Icons.star
                            : Icons.star_border,
                        size: 16.sp,
                        color: Colors.amber,
                      );
                    }),
                  if (showRating) SizedBox(width: 8.w),
                  Flexible(
                    child: Text(
                      value,
                      style: TextStyle(
                        fontSize: 14.sp,
                        color: Colors.black87,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSkillsSection(List<String> skillList) {
    return Container(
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: EdgeInsets.all(16.w),
            decoration: BoxDecoration(
              color: Colors.purple.withValues(alpha: 0.1),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(16.r),
                topRight: Radius.circular(16.r),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: EdgeInsets.all(8.w),
                  decoration: BoxDecoration(
                    color: Colors.purple.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  child: Icon(Icons.code_outlined, size: 20.sp, color: Colors.purple),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Text(
                    'Kỹ năng',
                    style: TextStyle(
                      fontSize: 18.sp,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF1A237E),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.all(16.w),
            child: skillList.isEmpty
                ? Text(
                    'Chưa có kỹ năng',
                    style: TextStyle(
                      fontSize: 14.sp,
                      color: Colors.grey[600],
                      fontStyle: FontStyle.italic,
                    ),
                  )
                : Wrap(
                    spacing: 8.w,
                    runSpacing: 8.h,
                    children: skillList.map((skill) {
                      return Container(
                        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
                        decoration: BoxDecoration(
                          color: Colors.blue.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20.r),
                          border: Border.all(
                            color: Colors.blue.withValues(alpha: 0.3),
                            width: 1,
                          ),
                        ),
                        child: Text(
                          skill,
                          style: TextStyle(
                            color: Colors.blue[700],
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
          ),
        ],
      ),
    );
  }
}
