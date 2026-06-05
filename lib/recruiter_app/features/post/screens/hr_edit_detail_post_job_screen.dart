import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import 'package:job_connect/config/constant/app_colors.dart';
import 'package:job_connect/config/utils/snackbar_app.dart';
import 'package:job_connect/config/utils/string_utils.dart';
import 'package:job_connect/config/widgets/button_primary_gradient.dart';
import 'package:job_connect/config/widgets/custom_app_bar_title_large.dart';
import 'package:job_connect/config/widgets/custom_text_field_with_label.dart';
import 'package:job_connect/config/widgets/overlay_loading.dart';
import 'package:job_connect/config/widgets/section_title.dart';
import 'package:job_connect/config/widgets/unfocus_widget.dart';
import 'package:job_connect/features/job/model/job_posting_model.dart';
import 'package:job_connect/features/job/service/job_posting_service.dart';

class HrEditDetailPostJobScreen extends StatefulWidget {
  final JobPostingModel jobPosting;
  final VoidCallback? onJobUpdated;

  const HrEditDetailPostJobScreen({
    super.key,
    required this.jobPosting,
    this.onJobUpdated,
  });

  @override
  State<HrEditDetailPostJobScreen> createState() => _HrEditDetailPostJobScreenState();
}

class _HrEditDetailPostJobScreenState extends State<HrEditDetailPostJobScreen> {
  final _formKey = GlobalKey<FormState>();
  final _jobPostingService = JobPostingService();
  bool _isLoading = false;

  late TextEditingController _titleController;
  late TextEditingController _salaryController;
  late TextEditingController _locationController;
  late TextEditingController _workTypeController;
  late TextEditingController _experienceLevelController;
  late TextEditingController _descriptionController;
  late TextEditingController _requirementsController;
  late TextEditingController _benefitsController;

  late DateTime _deadline;
  late TextEditingController _deadlineController;

  /// Kiểm tra xem string có chứa HTML tags không
  bool _containsHtml(String? text) {
    if (text == null || text.isEmpty) return false;
    final htmlRegex = RegExp(r'<[^>]+>');
    return htmlRegex.hasMatch(text);
  }

  /// Strip HTML tags từ text để hiển thị plain text trong TextField
  String _stripHtmlForEdit(String? text) {
    if (text == null || text.isEmpty) return '';
    if (_containsHtml(text)) {
      return StringUtils.removeHtmlTags(text).trim();
    }
    return text;
  }

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.jobPosting.title);
    _salaryController = TextEditingController(text: (widget.jobPosting.salary ?? 0).toString());
    _locationController = TextEditingController(text: widget.jobPosting.location);
    _workTypeController = TextEditingController(text: widget.jobPosting.workType);
    _experienceLevelController = TextEditingController(text: widget.jobPosting.experienceLevel);
    // Strip HTML tags từ description, requirements, benefits để hiển thị plain text
    _descriptionController = TextEditingController(
      text: _stripHtmlForEdit(widget.jobPosting.description),
    );
    _requirementsController = TextEditingController(
      text: _stripHtmlForEdit(widget.jobPosting.requirements),
    );
    _benefitsController = TextEditingController(
      text: _stripHtmlForEdit(widget.jobPosting.benefits),
    );
    _deadline = widget.jobPosting.applicationDeadline ?? DateTime.now();
    _deadlineController = TextEditingController(
      text: DateFormat('dd/MM/yyyy').format(_deadline),
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _salaryController.dispose();
    _locationController.dispose();
    _workTypeController.dispose();
    _experienceLevelController.dispose();
    _descriptionController.dispose();
    _requirementsController.dispose();
    _benefitsController.dispose();
    _deadlineController.dispose();
    super.dispose();
  }

  Future<void> _pickDeadline() async {
    final now = DateTime.now();
    // Đảm bảo initialDate không nhỏ hơn firstDate
    final initialDate = _deadline.isBefore(now) ? now : _deadline;
    
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: now,
      lastDate: DateTime(now.year + 1),
    );
    if (picked != null) {
      setState(() {
        _deadline = picked;
        _deadlineController.text = DateFormat('dd/MM/yyyy').format(picked);
      });
    }
  }

  /// Map WorkType từ UI format sang API enum format
  String _mapWorkTypeToApiFormat(String workType) {
    final normalized = workType.trim().toLowerCase();
    
    final mapping = {
      'full-time': 'fulltime',
      'fulltime': 'fulltime',
      'part-time': 'parttime',
      'parttime': 'parttime',
      'temporary': 'parttime',
      'freelancer': 'freelancer',
      'remote': 'remote',
      'internship': 'internship',
      'fresher': 'fresher',
      'senior': 'senior',
      'junior': 'junior',
      'contract': 'parttime',
    };
    
    if (mapping.containsKey(normalized)) {
      return mapping[normalized]!;
    }
    
    return normalized.replaceAll('-', '').replaceAll(' ', '');
  }

  Future<void> _onSave() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // Parse salary
      final salaryText = _salaryController.text.trim();
      final salary = salaryText.isNotEmpty 
          ? (double.tryParse(salaryText) ?? 0.0)
          : 0.0;

      // Map workType
      final workTypeRaw = _workTypeController.text.trim();
      final workType = workTypeRaw.isNotEmpty 
          ? _mapWorkTypeToApiFormat(workTypeRaw)
          : widget.jobPosting.workType;

      // Lấy các giá trị từ controller, đảm bảo không rỗng
      final title = _titleController.text.trim();
      final description = _descriptionController.text.trim();
      final requirements = _requirementsController.text.trim();
      final location = _locationController.text.trim();
      final experienceLevel = _experienceLevelController.text.trim();
      final benefits = _benefitsController.text.trim();

      // Validate các trường bắt buộc
      if (title.isEmpty) {
        SnackbarApp.show(
          context,
          title: 'Lỗi',
          message: 'Vui lòng nhập tiêu đề',
          backgroundColor: BackgroundColors.backgroundErrorPrimary,
        );
        setState(() => _isLoading = false);
        return;
      }

      if (description.isEmpty) {
        SnackbarApp.show(
          context,
          title: 'Lỗi',
          message: 'Vui lòng nhập mô tả công việc',
          backgroundColor: BackgroundColors.backgroundErrorPrimary,
        );
        setState(() => _isLoading = false);
        return;
      }

      if (requirements.isEmpty) {
        SnackbarApp.show(
          context,
          title: 'Lỗi',
          message: 'Vui lòng nhập yêu cầu',
          backgroundColor: BackgroundColors.backgroundErrorPrimary,
        );
        setState(() => _isLoading = false);
        return;
      }

      if (location.isEmpty) {
        SnackbarApp.show(
          context,
          title: 'Lỗi',
          message: 'Vui lòng nhập địa điểm',
          backgroundColor: BackgroundColors.backgroundErrorPrimary,
        );
        setState(() => _isLoading = false);
        return;
      }

      if (experienceLevel.isEmpty) {
        SnackbarApp.show(
          context,
          title: 'Lỗi',
          message: 'Vui lòng nhập kinh nghiệm',
          backgroundColor: BackgroundColors.backgroundErrorPrimary,
        );
        setState(() => _isLoading = false);
        return;
      }

      // Tạo JobPostingModel với dữ liệu đã chỉnh sửa
      // Khi đăng lại, set status = 'open' để đăng lên luôn không cần chờ xác nhận
      final updatedJob = widget.jobPosting.copyWith(
        title: title,
        description: description,
        requirements: requirements,
        salary: salary > 0 ? salary : null,
        location: location,
        workType: workType,
        experienceLevel: experienceLevel,
        applicationDeadline: _deadline,
        benefits: benefits.isNotEmpty ? benefits : null,
        postStatus: 'open', // Đăng lại luôn với status 'open'
        updatedAt: DateTime.now(), // Cập nhật thời gian chỉnh sửa
      );

      // Update job posting (sẽ tự động set status = 'open' trong DTO)
      await _jobPostingService.updateJobPosting(
        jobId: widget.jobPosting.idJobPost,
        jobPosting: updatedJob,
      );

      if (!mounted) return;

      // Gọi callback để refresh danh sách
      widget.onJobUpdated?.call();

      SnackbarApp.show(
        context,
        title: 'Thông báo',
        message: 'Đã cập nhật và đăng lại tin tuyển dụng thành công',
        backgroundColor: BackgroundColors.backgroundSuccessPrimary,
      );

      // Quay lại màn hình trước
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      SnackbarApp.show(
        context,
        title: 'Thông báo',
        message: 'Lỗi: ${e.toString()}',
        backgroundColor: BackgroundColors.backgroundErrorPrimary,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Widget _buildField(String label, TextEditingController controller,
      {int maxLines = 1, IconData? icon, TextInputType? inputType, List<TextInputFormatter>? inputFormatters}) {
    return Padding(
      padding: EdgeInsets.only(bottom: 16.h),
      child: CustomTextFieldWithLabel(
        labelTextColor: Colors.black87,
        controller: controller,
        label: label,
        hintText: 'Nhập $label',
        icon: icon ?? Icons.edit_outlined,
        maxLines: maxLines,
        keyboardType: inputType ?? TextInputType.text,
        inputFormatters: inputFormatters,
        validator: (value) =>
            value == null || value.isEmpty ? 'Vui lòng nhập $label' : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return OverlayLoading(
      isLoading: _isLoading,
      child: Scaffold(
        backgroundColor: const Color(0xFFF7F9FC),
        appBar: const CustomAppbarTitleLarge(title: "Sửa tin tuyển dụng"),
        body: UnfocusWidget(
          child: SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(20.w),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Thông tin cơ bản
                    SectionTitle(
                      title: "THÔNG TIN CƠ BẢN",
                      icon: Icons.info_outline,
                      fontSize: 16.sp,
                    ),
                    SizedBox(height: 16.h),
                    _buildField(
                      "Tiêu đề",
                      _titleController,
                      icon: Icons.title_outlined,
                    ),
                    _buildField(
                      "Mức lương",
                      _salaryController,
                      icon: Icons.payments_outlined,
                      inputType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    ),
                    _buildField(
                      "Địa điểm",
                      _locationController,
                      icon: Icons.location_on_outlined,
                    ),
                    _buildField(
                      "Hình thức làm việc",
                      _workTypeController,
                      icon: Icons.work_outline,
                    ),
                    _buildField(
                      "Kinh nghiệm",
                      _experienceLevelController,
                      icon: Icons.timeline_outlined,
                    ),
                    Padding(
                      padding: EdgeInsets.only(bottom: 16.h),
                      child: CustomTextFieldWithLabel(
                        labelTextColor: Colors.black87,
                        controller: _deadlineController,
                        label: "Hạn nộp hồ sơ",
                        hintText: "Chọn ngày hết hạn",
                        icon: Icons.calendar_today_outlined,
                        readOnly: true,
                        onTap: () => _pickDeadline(),
                        suffixIcon: Icons.calendar_today,
                        onSuffixIconTap: () => _pickDeadline(),
                      ),
                    ),
                    SizedBox(height: 24.h),
                    
                    // Mô tả công việc
                    SectionTitle(
                      title: "MÔ TẢ CÔNG VIỆC",
                      icon: Icons.description_outlined,
                      fontSize: 16.sp,
                    ),
                    SizedBox(height: 16.h),
                    _buildField(
                      "Mô tả công việc",
                      _descriptionController,
                      icon: Icons.description_outlined,
                      maxLines: 6,
                    ),
                    SizedBox(height: 24.h),
                    
                    // Yêu cầu
                    SectionTitle(
                      title: "YÊU CẦU",
                      icon: Icons.assignment_outlined,
                      fontSize: 16.sp,
                    ),
                    SizedBox(height: 16.h),
                    _buildField(
                      "Yêu cầu",
                      _requirementsController,
                      icon: Icons.rule_outlined,
                      maxLines: 6,
                    ),
                    SizedBox(height: 24.h),
                    
                    // Quyền lợi
                    SectionTitle(
                      title: "QUYỀN LỢI",
                      icon: Icons.card_giftcard_outlined,
                      fontSize: 16.sp,
                    ),
                    SizedBox(height: 16.h),
                    _buildField(
                      "Quyền lợi",
                      _benefitsController,
                      icon: Icons.card_giftcard_outlined,
                      maxLines: 6,
                    ),
                    SizedBox(height: 32.h),
                    
                    // Nút lưu
                    _isLoading
                        ? Container(
                            height: 55.h,
                            width: double.infinity,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14.r),
                              color: Colors.grey.shade300,
                            ),
                            child: Center(
                              child: SizedBox(
                                width: 24.w,
                                height: 24.h,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    Colors.grey.shade600,
                                  ),
                                ),
                              ),
                            ),
                          )
                        : ButtonPrimaryGradient(
                            text: 'LƯU VÀ ĐĂNG LẠI',
                            onPressed: () => _onSave(),
                          ),
                    SizedBox(height: 16.h),
                    ButtonPrimaryGradient(
                      text: 'HỦY',
                      onPressed: () => Navigator.pop(context),
                      gradientColors: [Colors.white, Colors.white],
                      textColor: Colors.black,
                    ),
                    SizedBox(height: 20.h),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
