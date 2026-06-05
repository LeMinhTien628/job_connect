import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:job_connect/features/job/model/job_posting_model.dart';
import 'package:job_connect/features/company/model/company_model.dart';
import 'package:job_connect/features/company/service/company_service.dart';
import 'package:intl/intl.dart';

class JobDetailScreen extends StatefulWidget {
  final JobPostingModel job;

  const JobDetailScreen({super.key, required this.job});

  @override
  State<JobDetailScreen> createState() => _JobDetailScreenState();
}

class _JobDetailScreenState extends State<JobDetailScreen> {
  CompanyModel? company;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCompany();
  }

  Future<void> _loadCompany() async {
    try {
      final result = await CompanyService().getCompanyById(id: widget.job.idCompany!);
      setState(() {
        company = result;
        isLoading = false;
      });
    } catch (e) {
      // Bỏ qua lỗi, không hiển thị lỗi nếu table không tồn tại
      if (!e.toString().toLowerCase().contains("doesn't exist") && 
          !e.toString().toLowerCase().contains("table")) {
        // Chỉ hiển thị lỗi nếu không phải lỗi database table
      }
      setState(() {
        isLoading = false;
      });
      debugPrint("❌ Lỗi khi load công ty: $e");
    }
  }

  String _formatSalary(double? salary) {
    if (salary == null) return "Thỏa thuận";
    if (salary >= 1000000) {
      return "${(salary / 1000000).toStringAsFixed(0)} triệu VNĐ";
    }
    return "${salary.toStringAsFixed(0)} VNĐ";
  }

  String _formatDate(DateTime? date) {
    if (date == null) return "Không có hạn";
    return DateFormat('dd/MM/yyyy').format(date);
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'open':
        return Colors.green;
      case 'closed':
        return Colors.red;
      case 'waiting':
        return Colors.orange;
      case 'editing':
        return Colors.blueGrey;
      default:
        return Colors.blue;
    }
  }

  String _getStatusText(String status) {
    switch (status) {
      case 'open':
        return 'Đang tuyển';
      case 'closed':
        return 'Đã đóng';
      case 'waiting':
        return 'Chờ duyệt';
      case 'editing':
        return 'Chỉnh sửa';
      default:
        return status;
    }
  }

  // Helper function để kiểm tra xem string có chứa HTML tags không
  bool _containsHtml(String? text) {
    if (text == null || text.isEmpty) return false;
    final htmlRegex = RegExp(r'<[^>]+>');
    return htmlRegex.hasMatch(text);
  }

  // Widget để hiển thị text hoặc HTML
  Widget _buildTextOrHtml(String? content) {
    if (content == null || content.trim().isEmpty) {
      return Text(
        'Chưa có nội dung.',
        style: TextStyle(
          fontSize: 15.sp,
          color: Colors.grey.shade600,
          fontStyle: FontStyle.italic,
        ),
      );
    }

    if (_containsHtml(content)) {
      // Nếu có HTML, dùng Html widget
      return Html(
        data: content,
        style: {
          "body": Style(
            fontSize: FontSize(15.sp),
            lineHeight: LineHeight.number(1.6),
            margin: Margins.zero,
            padding: HtmlPaddings.zero,
            color: Colors.black87,
            letterSpacing: 0.2,
          ),
          "p": Style(
            margin: Margins.only(bottom: 8.h),
          ),
          "ul": Style(
            margin: Margins.only(bottom: 8.h),
          ),
          "ol": Style(
            margin: Margins.only(bottom: 8.h),
          ),
          "li": Style(
            margin: Margins.only(bottom: 4.h),
          ),
        },
      );
    } else {
      // Nếu không có HTML, dùng Text widget
      return Text(
        content,
        style: TextStyle(
          fontSize: 15.sp,
          height: 1.6,
          color: Colors.black87,
          letterSpacing: 0.2,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final statusColor = _getStatusColor(widget.job.postStatus);
    
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 200.h,
            pinned: true,
            elevation: 0,
            systemOverlayStyle: SystemUiOverlayStyle.light,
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
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20.w),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(height: 40.h),
                        Container(
                          padding: EdgeInsets.all(16.w),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(16.r),
                          ),
                          child: Icon(
                            Icons.work_outline,
                            size: 48.sp,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(height: 16.h),
                        Text(
                          isLoading
                              ? "Đang tải..."
                              : (company?.companyName ?? "Công ty chưa cập nhật"),
                          style: TextStyle(
                            fontSize: 20.sp,
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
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
                  // Title và Status
                  Container(
                    padding: EdgeInsets.all(20.w),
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
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                widget.job.title,
                                style: TextStyle(
                                  fontSize: 24.sp,
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFF1A237E),
                                  height: 1.3,
                                ),
                              ),
                            ),
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 12.w,
                                vertical: 6.h,
                              ),
                              decoration: BoxDecoration(
                                color: statusColor.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(20.r),
                                border: Border.all(
                                  color: statusColor,
                                  width: 1.5,
                                ),
                              ),
                              child: Text(
                                _getStatusText(widget.job.postStatus),
                                style: TextStyle(
                                  fontSize: 12.sp,
                                  fontWeight: FontWeight.bold,
                                  color: statusColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 16.h),
                        Wrap(
                          spacing: 12.w,
                          runSpacing: 12.h,
                          children: [
                            _infoChip(
                              Icons.payments_outlined,
                              _formatSalary(widget.job.salary),
                              Colors.orange,
                            ),
                            _infoChip(
                              Icons.calendar_today_outlined,
                              _formatDate(widget.job.applicationDeadline),
                              Colors.blue,
                            ),
                            _infoChip(
                              Icons.location_on_outlined,
                              widget.job.location.isNotEmpty ? widget.job.location : 'Chưa cập nhật',
                              Colors.red,
                            ),
                            _infoChip(
                              Icons.work_outline,
                              widget.job.workType.isNotEmpty ? widget.job.workType : 'Chưa cập nhật',
                              Colors.purple,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 20.h),
                  
                  // Mô tả công việc
                  _buildSection(
                    "Mô tả công việc",
                    widget.job.description.isNotEmpty ? widget.job.description : null,
                    Icons.description_outlined,
                    Colors.blue,
                  ),
                  
                  // Yêu cầu
                  _buildSection(
                    "Yêu cầu",
                    widget.job.requirements.isNotEmpty ? widget.job.requirements : null,
                    Icons.rule_outlined,
                    Colors.orange,
                  ),
                  
                  // Quyền lợi
                  if (widget.job.benefits != null && widget.job.benefits!.isNotEmpty)
                    _buildSection(
                      "Quyền lợi",
                      widget.job.benefits,
                      Icons.card_giftcard_outlined,
                      Colors.green,
                    ),
                  
                  // Thông tin bổ sung
                  SizedBox(height: 12.h),
                  Container(
                    padding: EdgeInsets.all(20.w),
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
                        Row(
                          children: [
                            Icon(
                              Icons.info_outline,
                              size: 20.sp,
                              color: const Color(0xFF1A237E),
                            ),
                            SizedBox(width: 8.w),
                            Text(
                              "Thông tin bổ sung",
                              style: TextStyle(
                                fontSize: 18.sp,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF1A237E),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 16.h),
                        _buildInfoRow(
                          Icons.school_outlined,
                          "Kinh nghiệm yêu cầu",
                          widget.job.experienceLevel.isNotEmpty ? widget.job.experienceLevel : "Chưa cập nhật",
                        ),
                        SizedBox(height: 12.h),
                        _buildInfoRow(
                          Icons.access_time_outlined,
                          "Ngày tạo",
                          _formatDate(widget.job.createdAt),
                        ),
                        if (widget.job.updatedAt != widget.job.createdAt) ...[
                          SizedBox(height: 12.h),
                          _buildInfoRow(
                            Icons.update_outlined,
                            "Cập nhật lần cuối",
                            _formatDate(widget.job.updatedAt),
                          ),
                        ],
                      ],
                    ),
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

  Widget _infoChip(IconData icon, String text, Color color, {int maxLines = 1}) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(
          color: color.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16.sp, color: color),
          SizedBox(width: 6.w),
          Flexible(
            child: Text(
              text,
              maxLines: maxLines,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13.sp,
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18.sp, color: Colors.grey.shade600),
        SizedBox(width: 12.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.sp,
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.w500,
                ),
              ),
              SizedBox(height: 4.h),
              Text(
                value,
                style: TextStyle(
                  fontSize: 14.sp,
                  color: Colors.black87,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSection(String title, String? content, IconData icon, Color color) {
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
            child: _buildTextOrHtml(content),
          ),
        ],
      ),
    );
  }
}
