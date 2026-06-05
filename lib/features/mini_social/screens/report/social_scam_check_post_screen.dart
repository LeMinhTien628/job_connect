import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:job_connect/config/utils/string_utils.dart';
import 'package:job_connect/config/widgets/custom_app_bar_title_large.dart';
import 'package:job_connect/config/widgets/section_title.dart';
import 'package:job_connect/config/widgets/unfocus_widget.dart';
import 'package:job_connect/features/mini_social/widgets/report_post/header_card.dart';
import 'package:job_connect/features/mini_social/view_model/job_fraud_detection_view_model.dart';
import 'package:provider/provider.dart';

class ScamCheckPostScreen extends StatefulWidget {
  const ScamCheckPostScreen({super.key});

  @override
  State<ScamCheckPostScreen> createState() => _ScamCheckPostScreenState();
}

class _ScamCheckPostScreenState extends State<ScamCheckPostScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _linkCtrl = TextEditingController();
  final _linkFocus = FocusNode();

  bool _loading = false;
  String? _summaryResult;
  List<String> _details = [];
  String? _resultType; // 'scam', 'suspicious', 'normal', 'good'
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    );
  }

  @override
  void dispose() {
    _linkCtrl.dispose();
    _linkFocus.dispose();
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _handleCheck() async {
    if (_formKey.currentState?.validate() != true) return;

    setState(() {
      _loading = true;
      _summaryResult = null;
      _details = [];
      _resultType = null;
    });

    try {
      final fraudVm = context.read<JobFraudDetectionViewModel>();
      final text = _linkCtrl.text.trim();
      
      // Gọi API để phân tích
      final prediction = await fraudVm.predictFraud(text);
      
      if (prediction != null) {
        setState(() {
          _loading = false;
          _resultType = prediction.resultType;
          
          switch (prediction.resultType) {
            case 'scam':
              _summaryResult = "Có dấu hiệu lừa đảo 🚨";
              _details = [
                "Xác suất lừa đảo: ${(prediction.fakeProbability * 100).toStringAsFixed(1)}%",
                if (prediction.foundFraudKeywords.isNotEmpty)
                  "Từ khóa đáng ngờ: ${prediction.foundFraudKeywords.join(', ')}",
                "Dự đoán: ${prediction.prediction}",
              ];
              break;
            case 'suspicious':
              _summaryResult = "Có dấu hiệu nghi ngờ ⚠️";
              _details = [
                "Xác suất lừa đảo: ${(prediction.fakeProbability * 100).toStringAsFixed(1)}%",
                if (prediction.foundFraudKeywords.isNotEmpty)
                  "Từ khóa đáng ngờ: ${prediction.foundFraudKeywords.join(', ')}",
                "Dự đoán: ${prediction.prediction}",
                "Cần kiểm tra thêm thông tin",
              ];
              break;
            case 'normal':
              _summaryResult = "Bài viết bình thường ℹ️";
              _details = [
                "Xác suất lừa đảo: ${(prediction.fakeProbability * 100).toStringAsFixed(1)}%",
                if (prediction.foundLegitKeywords.isNotEmpty)
                  "Từ khóa hợp lệ: ${prediction.foundLegitKeywords.join(', ')}",
                "Dự đoán: ${prediction.prediction}",
              ];
              break;
            case 'good':
              _summaryResult = "Bài viết đáng tin cậy ✅";
              _details = [
                "Xác suất lừa đảo: ${(prediction.fakeProbability * 100).toStringAsFixed(1)}%",
                if (prediction.foundLegitKeywords.isNotEmpty)
                  "Từ khóa hợp lệ: ${prediction.foundLegitKeywords.join(', ')}",
                "Dự đoán: ${prediction.prediction}",
                "Không có dấu hiệu bất thường",
              ];
              break;
            default:
              _summaryResult = "Không xác định được";
              _details = ["Không thể phân tích bài viết"];
          }
        });
      } else {
        setState(() {
          _loading = false;
          _summaryResult = "Lỗi khi phân tích";
          _details = [fraudVm.errorMessage ?? "Không thể kết nối đến dịch vụ"];
        });
      }
    } catch (e) {
      setState(() {
        _loading = false;
        _summaryResult = "Lỗi khi phân tích";
        _details = [e.toString()];
      });
    }

    _animationController.forward();
  }

  // Helper methods để lấy màu sắc và icon dựa trên trạng thái
  MaterialColor _getResultMaterialColor() {
    switch (_resultType) {
      case 'scam':
        return Colors.red;
      case 'suspicious':
        return Colors.orange;
      case 'normal':
        return Colors.blue;
      case 'good':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  List<Color> _getResultGradientColors() {
    switch (_resultType) {
      case 'scam':
        return [
          Colors.red.shade50,
          Colors.red.shade100,
          Colors.pink.shade50,
        ];
      case 'suspicious':
        return [
          Colors.orange.shade50,
          Colors.orange.shade100,
          Colors.amber.shade50,
        ];
      case 'normal':
        return [
          Colors.blue.shade50,
          Colors.blue.shade100,
          Colors.cyan.shade50,
        ];
      case 'good':
        return [
          Colors.green.shade50,
          Colors.green.shade100,
          Colors.teal.shade50,
        ];
      default:
        return [Colors.grey.shade50, Colors.grey.shade100];
    }
  }

  IconData _getResultIcon() {
    switch (_resultType) {
      case 'scam':
        return Icons.warning_amber_rounded;
      case 'suspicious':
        return Icons.warning_rounded;
      case 'normal':
        return Icons.info_rounded;
      case 'good':
        return Icons.check_circle;
      default:
        return Icons.help_outline;
    }
  }

  // TextInputFormatter để loại bỏ HTML tags khi paste
  TextInputFormatter _getHtmlStripFormatter() {
    return TextInputFormatter.withFunction((oldValue, newValue) {
      final newText = newValue.text;
      // Kiểm tra xem có HTML tags không
      final hasHtml = RegExp(r'<[^>]+>').hasMatch(newText);
      if (hasHtml) {
        // Loại bỏ HTML tags
        final cleanedText = StringUtils.removeHtmlTags(newText);
        // Decode HTML entities (nếu có)
        final decodedText = cleanedText
            .replaceAll('&nbsp;', ' ')
            .replaceAll('&amp;', '&')
            .replaceAll('&lt;', '<')
            .replaceAll('&gt;', '>')
            .replaceAll('&quot;', '"')
            .replaceAll('&#39;', "'")
            .replaceAll('&apos;', "'");
        
        return TextEditingValue(
          text: decodedText,
          selection: TextSelection.collapsed(offset: decodedText.length),
        );
      }
      return newValue;
    });
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: CustomAppbarTitleLarge(
        title: 'Kiểm tra bài viết',
        backgroundColor: Colors.transparent,
      ),
      body: UnfocusWidget(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 24.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(height: 16.h),
              // Header Card
              HeaderCard(
                title: 'Kiểm tra độ an toàn',
                subtitle: 'Nhập nội dung bài viết để phân tích',
                author: 'Phát hiện dấu hiệu lừa đảo',
                gradientColors: [
                  Colors.orange.shade50,
                  Colors.amber.shade100,
                  Colors.yellow.shade50,
                ],
                titleColor: Colors.orange.shade700,
              ),
              SizedBox(height: 24.h),
              // Section Title
              SectionTitle(
                icon: Icons.article_rounded,
                title: 'Nhập nội dung bài viết',
                iconColor: Colors.orange.shade600,
                textColor: Colors.black,
              ),
              SizedBox(height: 12.h),
              // Input Field
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16.r),
                  border: Border.all(
                    color: _linkFocus.hasFocus
                        ? Colors.orange.shade500
                        : Colors.grey.shade300,
                    width: _linkFocus.hasFocus ? 2 : 1,
                  ),
                  boxShadow: _linkFocus.hasFocus
                      ? [
                          BoxShadow(
                            color: Colors.orange.withValues(alpha: 0.2),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : [],
                ),
                child: Form(
                  key: _formKey,
                  child: TextFormField(
                    controller: _linkCtrl,
                    focusNode: _linkFocus,
                    maxLines: 8,
                    minLines: 4,
                    inputFormatters: [
                      _getHtmlStripFormatter(),
                    ],
                    decoration: InputDecoration(
                      hintText: "Dán nội dung bài viết tuyển dụng tại đây...\n\nVí dụ:\n- Tiêu đề công việc\n- Mô tả công việc\n- Yêu cầu\n- Mức lương\n- Địa điểm làm việc\n- Hình thức\n- Cấp bậc\n- Đãi ngộ",
                      hintStyle: TextStyle(
                        color: Colors.grey.shade400,
                        fontSize: 14.sp,
                      ),
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 16.h),
                      prefixIcon: Icon(
                        Icons.article,
                        color: _linkFocus.hasFocus
                            ? Colors.orange.shade600
                            : Colors.grey.shade400,
                      ),
                      prefixIconConstraints: BoxConstraints(
                        minWidth: 48.w,
                        minHeight: 48.h,
                      ),
                    ),
                    style: TextStyle(fontSize: 14.sp),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return "Vui lòng nhập nội dung bài viết";
                      }
                      if (v.trim().length < 10) {
                        return "Nội dung quá ngắn (tối thiểu 10 ký tự)";
                      }
                      return null;
                    },
                  ),
                ),
              ),
              SizedBox(height: 20.h),
              // Analyze Button
              _buildAnalyzeButton(),
              // Results Section
              if (_summaryResult != null) ...[
                SizedBox(height: 32.h),
                FadeTransition(
                  opacity: _fadeAnimation,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SectionTitle(
                        icon: Icons.analytics_outlined,
                        title: 'Kết quả phân tích',
                        iconColor: _getResultMaterialColor().shade600,
                        textColor: Colors.black,
                      ),
                      SizedBox(height: 16.h),
                      // Summary Card
                      _buildSummaryCard(),
                      SizedBox(height: 16.h),
                      // Details
                      ..._details.map((detail) => Padding(
                            padding: EdgeInsets.only(bottom: 12.h),
                            child: _buildDetailCard(detail),
                          )),
                      SizedBox(height: 20.h),
                      // Warning Text
                      Container(
                        padding: EdgeInsets.all(16.w),
                        decoration: BoxDecoration(
                          color: Colors.orange.shade50,
                          borderRadius: BorderRadius.circular(12.r),
                          border: Border.all(
                            color: Colors.orange.shade200,
                            width: 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.info_outline_rounded,
                              color: Colors.orange.shade700,
                              size: 20.sp,
                            ),
                            SizedBox(width: 12.w),
                            Expanded(
                              child: Text(
                                'Kết quả phân tích chỉ mang tính tham khảo.\nHãy cẩn thận trước khi tin tưởng bài viết.',
                                style: TextStyle(
                                  fontSize: 12.sp,
                                  color: Colors.orange.shade800,
                                  height: 1.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 20.h),
                      // Action Buttons
                      _buildReportButton(),
                      SizedBox(height: 12.h),
                      _buildHomeButton(),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAnalyzeButton() {
    return GestureDetector(
      onTap: _loading ? null : _handleCheck,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: 54.h,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16.r),
          gradient: LinearGradient(
            colors: _loading
                ? [Colors.grey.shade400, Colors.grey.shade500]
                : [
                    Colors.orange.shade400,
                    Colors.orange.shade600,
                  ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: _loading
              ? []
              : [
                  BoxShadow(
                    color: Colors.orange.withValues(alpha: 0.35),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
        ),
        child: Center(
          child: _loading
              ? SizedBox(
                  width: 24.w,
                  height: 24.w,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.search_rounded,
                      color: Colors.white,
                      size: 20.sp,
                    ),
                    SizedBox(width: 8.w),
                    Text(
                      "Phân tích",
                      style: TextStyle(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildSummaryCard() {
    final resultMaterialColor = _getResultMaterialColor();
    final gradientColors = _getResultGradientColors();
    final icon = _getResultIcon();
    
    return Container(
      padding: EdgeInsets.all(20.w),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16.r),
        boxShadow: [
          BoxShadow(
            color: resultMaterialColor.withValues(alpha: 0.2),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(12.w),
            decoration: BoxDecoration(
              color: resultMaterialColor.shade100,
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: resultMaterialColor.shade700,
              size: 28.sp,
            ),
          ),
          SizedBox(width: 16.w),
          Expanded(
            child: Text(
              _summaryResult!,
              style: TextStyle(
                fontSize: 16.sp,
                fontWeight: FontWeight.w700,
                color: resultMaterialColor.shade800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailCard(String detail) {
    final resultMaterialColor = _getResultMaterialColor();
    final icon = _getResultIcon();
    
    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(
          color: resultMaterialColor.shade200,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: 20.sp,
            color: resultMaterialColor.shade600,
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Text(
              detail,
              style: TextStyle(
                fontSize: 14.sp,
                color: Colors.black87,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReportButton() {
    final resultMaterialColor = _getResultMaterialColor();
    
    // Lấy màu gradient dựa trên trạng thái
    List<Color> gradientColors;
    switch (_resultType) {
      case 'scam':
        gradientColors = [
          Colors.red.shade400,
          Colors.red.shade600,
        ];
        break;
      case 'suspicious':
        gradientColors = [
          Colors.orange.shade400,
          Colors.orange.shade600,
        ];
        break;
      case 'normal':
        gradientColors = [
          Colors.blue.shade400,
          Colors.blue.shade600,
        ];
        break;
      case 'good':
        gradientColors = [
          Colors.green.shade400,
          Colors.green.shade600,
        ];
        break;
      default:
        gradientColors = [
          Colors.grey.shade400,
          Colors.grey.shade600,
        ];
    }
    
    return GestureDetector(
      onTap: () {
        context.push("/social/report");
      },
      child: Container(
        height: 54.h,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16.r),
          gradient: LinearGradient(
            colors: gradientColors,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: resultMaterialColor.withValues(alpha: 0.35),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Center(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.report_problem_rounded,
                color: Colors.white,
                size: 20.sp,
              ),
              SizedBox(width: 8.w),
              Text(
                "Báo cáo bài viết",
                style: TextStyle(
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHomeButton() {
    return GestureDetector(
      onTap: () {
        context.push("/social-feed");
      },
      child: Container(
        height: 54.h,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(
            color: Colors.grey.shade300,
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Center(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.home_rounded,
                color: Colors.orange.shade600,
                size: 20.sp,
              ),
              SizedBox(width: 8.w),
              Text(
                "Quay về trang chủ",
                style: TextStyle(
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
