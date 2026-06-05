import 'package:flutter/material.dart';
import 'package:job_connect/config/error/server_exception.dart';
import 'package:job_connect/features/mini_social/model/report_model.dart';
import 'package:job_connect/features/mini_social/model/report_type_model.dart';
import 'package:job_connect/features/mini_social/service/report_service.dart';
import 'package:job_connect/features/mini_social/service/report_type_service.dart';

class ReportViewModel extends ChangeNotifier {
  final ReportService _reportService = ReportService();
  final ReportTypeService _reportTypeService = ReportTypeService();

  // STATE
  bool _isLoading = false;
  String? _errorMessage;
  List<ReportModel> _reports = [];
  List<ReportTypeModel> _reportTypes = [];
  bool _isSuccess = false;

  // GETTERS
  List<ReportModel> get reports => _reports;
  List<ReportTypeModel> get reportTypes => _reportTypes;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isSuccess => _isSuccess;

  // PRIVATE SET STATE
  void _setState({
    bool? isLoading,
    String? errorMessage,
    List<ReportModel>? reports,
    List<ReportTypeModel>? reportTypes,
    bool? isSuccess,
  }) {
    _isLoading = isLoading ?? _isLoading;
    _errorMessage = errorMessage;
    _reports = reports ?? _reports;
    _reportTypes = reportTypes ?? _reportTypes;
    _isSuccess = isSuccess ?? _isSuccess;
    notifyListeners();
  }

  // API HANDLER
  Future<void> _handleApiCall<T>({
    required Future<T> Function() apiCall,
    void Function(T)? onSuccess,
  }) async {
    _setState(isLoading: true, errorMessage: null, isSuccess: false);
    try {
      final result = await apiCall();
      if (onSuccess != null) onSuccess(result);
      _setState(isLoading: false, isSuccess: true);
    } on ServerException catch (e) {
      _setState(isLoading: false, errorMessage: e.err, isSuccess: false);
    } catch (e) {
      _setState(isLoading: false, errorMessage: e.toString(), isSuccess: false);
    }
  }

  // GET ALL REPORTS
  Future<void> getAllReports() async {
    await _handleApiCall<List<ReportModel>>(
      apiCall: () => _reportService.getAllReports(),
      onSuccess: (data) {
        _setState(reports: data);
      },
    );
  }

  // GET REPORT BY ID
  Future<ReportModel?> getReportById(String id) async {
    ReportModel? result;
    await _handleApiCall<ReportModel>(
      apiCall: () => _reportService.getReportById(id),
      onSuccess: (data) {
        result = data;
      },
    );
    return result;
  }

  // GET ALL REPORT TYPES
  Future<void> getAllReportTypes() async {
    await _handleApiCall<List<ReportTypeModel>>(
      apiCall: () => _reportTypeService.getAllReportTypes(),
      onSuccess: (data) {
        _setState(reportTypes: data);
      },
    );
  }

  // GET REPORT TYPE BY ID
  Future<ReportTypeModel?> getReportTypeById(int id) async {
    ReportTypeModel? result;
    await _handleApiCall<ReportTypeModel>(
      apiCall: () => _reportTypeService.getReportTypeById(id),
      onSuccess: (data) {
        result = data;
      },
    );
    return result;
  }

  // CREATE REPORT
  Future<bool> createReport({
    required String userId,
    required int reportTypeId,
    required String targetType,
    required String targetId,
    String? title,
    String? content,
    String status = 'pending',
    String? severity,
    required String evidenceUrl,
  }) async {
    bool success = false;
    await _handleApiCall<ReportModel>(
      apiCall: () => _reportService.createReport(
        userId: userId,
        reportTypeId: reportTypeId,
        targetType: targetType,
        targetId: targetId,
        title: title,
        content: content,
        status: status,
        severity: severity,
        evidenceUrl: evidenceUrl,
      ),
      onSuccess: (data) {
        success = true;
        // Thêm vào danh sách nếu cần
        _setState(reports: [data, ..._reports]);
      },
    );
    return success;
  }

  // UPDATE REPORT
  Future<bool> updateReport({
    required String id,
    required int reportTypeId,
    required String status,
    String? severity,
    String? title,
    String? content,
    String? evidenceUrl,
    String? handledBy,
    DateTime? handledAt,
    String? adminNote,
  }) async {
    bool success = false;
    await _handleApiCall<void>(
      apiCall: () => _reportService.updateReport(
        id: id,
        reportTypeId: reportTypeId,
        status: status,
        severity: severity,
        title: title,
        content: content,
        evidenceUrl: evidenceUrl,
        handledBy: handledBy,
        handledAt: handledAt,
        adminNote: adminNote,
      ),
      onSuccess: (_) {
        success = true;
        // Refresh danh sách
        getAllReports();
      },
    );
    return success;
  }

  // DELETE REPORT
  Future<bool> deleteReport(String id) async {
    bool success = false;
    await _handleApiCall<void>(
      apiCall: () => _reportService.deleteReport(id),
      onSuccess: (_) {
        success = true;
        // Xóa khỏi danh sách
        _setState(reports: _reports.where((r) => r.reportId != id).toList());
      },
    );
    return success;
  }

  // CLEAR ERROR
  void clearError() {
    _setState(errorMessage: null);
  }
}

