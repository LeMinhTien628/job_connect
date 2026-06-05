import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:job_connect/config/constant/app_colors.dart';
import 'package:job_connect/config/utils/snackbar_app.dart';
import 'package:job_connect/config/widgets/custom_app_bar_title_large.dart';
import 'package:job_connect/config/widgets/section_title.dart';
import 'package:job_connect/features/mini_social/widgets/report_post/glass_card.dart';
import 'package:job_connect/features/mini_social/widgets/report_post/header_card.dart';
import 'package:job_connect/config/widgets/unfocus_widget.dart';
import 'package:job_connect/features/mini_social/view_model/report_view_model.dart';
import 'package:provider/provider.dart';

class SocialReportCommentScreen extends StatefulWidget {
  final String commentId;
  final String reporterId;
  final String? commentContent;
  final String? authorName;

  const SocialReportCommentScreen({
    super.key,
    required this.commentId,
    required this.reporterId,
    this.commentContent,
    this.authorName,
  });

  @override
  State<SocialReportCommentScreen> createState() => _SocialReportCommentScreenState();
}

class _SocialReportCommentScreenState extends State<SocialReportCommentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _detailsCtrl = TextEditingController();
  String? _selectedReason;
  bool _submitting = false;

  final _reasons = const [
    'Bình luận spam / Quảng cáo',
    'Ngôn từ thù ghét / Xúc phạm',
    'Bình luận sai sự thật',
    'Bình luận không liên quan',
    'Bình luận lừa đảo',
    'Bình luận khiêu dâm / Phản cảm',
    'Khác',
  ];

  late ReportViewModel _reportVm;

  @override
  void initState() {
    super.initState();
    _reportVm = context.read<ReportViewModel>();
    // Load report types khi mở màn hình
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _reportVm.getAllReportTypes();
    });
  }

  @override
  void dispose() {
    _detailsCtrl.dispose();
    super.dispose();
  }

  // Map reason string sang reportTypeId (tạm thời dùng index + 1, sau này có thể map với report types thực tế)
  int? _getReportTypeIdFromReason(String? reason) {
    if (reason == null) return null;
    // Tìm report type có name tương tự với reason
    final reportTypes = _reportVm.reportTypes;
    if (reportTypes.isEmpty) {
      // Nếu chưa load được report types, dùng index + 1 làm fallback
      final index = _reasons.indexOf(reason);
      return index >= 0 ? index + 1 : 1;
    }
    
    // Tìm report type có name gần giống với reason
    for (var rt in reportTypes) {
      if (rt.name.toLowerCase().contains(reason.toLowerCase().split(' ').first) ||
          reason.toLowerCase().contains(rt.name.toLowerCase())) {
        return rt.reportTypeId;
      }
    }
    
    // Fallback: dùng report type đầu tiên
    return reportTypes.isNotEmpty ? reportTypes.first.reportTypeId : 1;
  }

  Future<void> _handleSubmit() async {
    if (_formKey.currentState?.validate() != true || _selectedReason == null) {
      SnackbarApp.show(
        context,
        title: "Thiếu thông tin",
        message: "Vui lòng chọn lý do báo cáo",
        backgroundColor: BackgroundColors.backgroundErrorPrimary,
      );
      return;
    }

    setState(() => _submitting = true);

    try {
      final reportTypeId = _getReportTypeIdFromReason(_selectedReason);
      if (reportTypeId == null) {
        throw Exception('Không tìm thấy loại báo cáo phù hợp');
      }

      final reason = _selectedReason == 'Khác' && _detailsCtrl.text.trim().isNotEmpty
          ? _detailsCtrl.text.trim()
          : _selectedReason!;

      final content = _detailsCtrl.text.trim().isNotEmpty 
          ? _detailsCtrl.text.trim() 
          : reason;

      // Tạo evidenceUrl từ content (có thể là URL hoặc text mô tả)
      // Trong thực tế, có thể upload ảnh chụp màn hình và lấy URL
      final evidenceUrl = 'https://evidence.jobconnect.com/comment/${widget.commentId}';

      final success = await _reportVm.createReport(
        userId: widget.reporterId,
        reportTypeId: reportTypeId,
        targetType: 'comment',
        targetId: widget.commentId,
        title: 'Báo cáo bình luận: $reason',
        content: content,
        status: 'pending',
        severity: 'medium',
        evidenceUrl: evidenceUrl,
      );

      if (mounted) {
        setState(() => _submitting = false);
        if (success && _reportVm.isSuccess) {
          SnackbarApp.show(
            context,
            title: "Thành công",
            message: "Báo cáo đã được gửi",
            backgroundColor: BackgroundColors.backgroundSuccessPrimary,
          );
          context.pop();
        } else {
          SnackbarApp.show(
            context,
            title: "Lỗi",
            message: _reportVm.errorMessage ?? "Không thể gửi báo cáo",
            backgroundColor: BackgroundColors.backgroundErrorPrimary,
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _submitting = false);
        SnackbarApp.show(
          context,
          title: "Lỗi",
          message: "Không thể gửi báo cáo: ${e.toString()}",
          backgroundColor: BackgroundColors.backgroundErrorPrimary,
        );
      }
    }
  }

  Widget _buildReasonWrap() {
    return Wrap(
      spacing: 8.w,
      runSpacing: 8.h,
      children: _reasons.map((r) {
        final isSel = r == _selectedReason;
        return InkWell(
          borderRadius: BorderRadius.circular(999.r),
          onTap: () => setState(() => _selectedReason = r),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: EdgeInsets.symmetric(vertical: 10.h, horizontal: 14.w),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999.r),
              gradient: isSel
                  ? LinearGradient(
                      colors: [
                        Colors.red.shade400,
                        Colors.red.shade600,
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    )
                  : null,
              color: isSel ? null : Colors.white.withValues(alpha: 0.9),
              border: Border.all(
                color: isSel
                    ? Colors.transparent
                    : Colors.grey.shade300,
                width: 1,
              ),
              boxShadow: isSel
                  ? [
                      BoxShadow(
                        color: Colors.red.withValues(alpha: 0.35),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      )
                    ]
                  : [],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isSel ? Icons.check_circle : Icons.circle_outlined,
                  size: 16.sp,
                  color: isSel ? Colors.white : Colors.red.shade400,
                ),
                SizedBox(width: 6.w),
                Text(
                  r,
                  style: TextStyle(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w600,
                    color: isSel ? Colors.white : Colors.black87,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildSubmitButton() {
    return GestureDetector(
      onTap: _submitting ? null : _handleSubmit,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: 54.h,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16.r),
          gradient: LinearGradient(
            colors: [
              Colors.red.shade400,
              Colors.red.shade600,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.red.withValues(alpha: 0.35),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Center(
          child: _submitting
              ? SizedBox(
                  height: 22.w,
                  width: 22.w,
                  child: const CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.send_rounded, color: Colors.white, size: 20.sp),
                    SizedBox(width: 8.w),
                    Text(
                      'Gửi báo cáo',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: CustomAppbarTitleLarge(
        title: 'Báo cáo bình luận',
        backgroundColor: Colors.transparent,
      ),
      body: Stack(
        children: [
          // Nền trắng xám
          Container(
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
            ),
          ),

          // Nội dung
          UnfocusWidget(
            child: SafeArea(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 24.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(height: 16.h),
                    HeaderCard(
                      title: 'Bạn đang báo cáo bình luận',
                      titleColor: Colors.red.shade600,  
                      subtitle: widget.authorName ?? 'Bình luận',
                      gradientColors: [
                        Colors.red.shade50,
                        Colors.red.shade100,
                        Colors.pink.shade50,
                      ],
                      author: widget.commentContent != null && widget.commentContent!.length > 50
                          ? '${widget.commentContent!.substring(0, 50)}...'
                          : widget.commentContent ?? 'Bình luận',
                      thumbnailUrl: null,
                    ),
                    SizedBox(height: 16.h),
                    SectionTitle(
                      icon: Icons.flag_rounded, 
                      title: 'Chọn lý do', 
                      textColor: Colors.black,
                      iconColor: Colors.black,
                    ),
                    SizedBox(height: 10.h),
                    _buildReasonWrap(),
                    SizedBox(height: 18.h),
                    SectionTitle(
                      icon: Icons.edit_note_rounded, 
                      title: 'Mô tả chi tiết',
                      textColor: Colors.black,
                      iconColor: Colors.black,
                    ),
                    SizedBox(height: 10.h),
                    GlassCard(
                      isPadding: false,
                      child: Form(
                        key: _formKey,
                        child: TextFormField(
                          controller: _detailsCtrl,
                          maxLines: null,
                          minLines: 6,
                          maxLength: 500,
                          style: TextStyle(fontSize: 14.sp),
                          decoration: InputDecoration(
                            hintText: _selectedReason == 'Khác'
                                ? 'Hãy mô tả chi tiết lý do báo cáo...'
                                : 'Hãy mô tả vấn đề, dẫn chứng (nếu có)...',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16.r),
                              borderSide: BorderSide(color: theme.dividerColor.withValues(alpha: 0.2)),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16.r),
                              borderSide: BorderSide(color: Colors.red.shade500, width: 1.2),
                            ),
                            contentPadding: EdgeInsets.all(14.w),
                            counterText: '',
                          ),
                          validator: (v) {
                            if ((_selectedReason == 'Khác') &&
                                (v == null || v.trim().isEmpty)) {
                              return 'Vui lòng mô tả khi chọn lý do "Khác".';
                            }
                            return null;
                          },
                        ),
                      ),
                    ),
                    SizedBox(height: 24.h),
                    _buildSubmitButton(),
                    SizedBox(height: 8.h),
                    Center(
                      child: Text(
                        'Báo cáo của bạn sẽ được xử lý trong thời gian sớm nhất.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12.sp,
                          color: Colors.red.shade600.withValues(alpha: 0.9),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

