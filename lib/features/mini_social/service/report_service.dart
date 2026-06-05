import 'package:job_connect/api/api_response_parser.dart';
import 'package:job_connect/config/constant/api_constants.dart';
import 'package:job_connect/config/enum/server_exception_type.dart';
import 'package:job_connect/config/error/server_exception.dart';
import 'package:job_connect/config/services/api_service.dart';
import 'package:job_connect/features/mini_social/model/report_model.dart';

class ReportService {
  final ApiService _apiService;

  ReportService() : _apiService = ApiService();

  Future<T> _handleApi<T>(
    Future<T> Function() action,
    String errorMsg,
  ) async {
    try {
      return await action();
    } on ServerException {
      rethrow;
    } catch (e) {
      throw ServerException(
        err: '$errorMsg: ${e.toString()}',
        type: ServerExceptionType.unknown,
      );
    }
  }

  // GET /api/Report - Lấy tất cả reports
  Future<List<ReportModel>> getAllReports() async {
    return _handleApi(
      () async {
        final res = await _apiService.get(endpoint: ApiConstants.reportEndpoint);
        return ApiResponseParser.parseList(
          res: res,
          fromJson: (json) => ReportModel.fromJson(json),
          errorMsg: 'Phản hồi không hợp lệ từ API (reports)',
        );
      },
      'Lỗi khi tải danh sách reports',
    );
  }

  // GET /api/Report/{id} - Lấy report theo ID
  Future<ReportModel> getReportById(String id) async {
    return _handleApi(
      () async {
        final endpoint = ApiConstants.reportByIdEndpoint.replaceFirst('{id}', id);
        final res = await _apiService.get(endpoint: endpoint);
        return ApiResponseParser.parseObject(
          res: res,
          fromJson: (json) => ReportModel.fromJson(json),
          errorMsg: 'Phản hồi không hợp lệ từ API (report by id)',
        );
      },
      'Lỗi khi tải report',
    );
  }

  // POST /api/Report - Tạo report mới
  Future<ReportModel> createReport({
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
    return _handleApi(
      () async {
        final body = {
          'userId': userId,
          'reportTypeId': reportTypeId,
          'targetType': targetType.toLowerCase(),
          'targetId': targetId.trim(),
          'title': title,
          'content': content,
          'status': status.toLowerCase(),
          'severity': severity?.toLowerCase() ?? 'low',
          'evidenceUrl': evidenceUrl.trim(),
        };

        final res = await _apiService.post(
          endpoint: ApiConstants.reportEndpoint,
          body: body,
        );
        return ApiResponseParser.parseObject(
          res: res,
          fromJson: (json) => ReportModel.fromJson(json),
          errorMsg: 'Phản hồi không hợp lệ từ API (tạo report)',
        );
      },
      'Lỗi khi tạo report',
    );
  }

  // PUT /api/Report/{id} - Cập nhật report
  Future<void> updateReport({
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
    return _handleApi(
      () async {
        final endpoint = ApiConstants.reportByIdEndpoint.replaceFirst('{id}', id);
        final body = <String, dynamic>{
          'reportTypeId': reportTypeId,
          'status': status.toLowerCase(),
        };

        if (severity != null) body['severity'] = severity.toLowerCase();
        if (title != null) body['title'] = title;
        if (content != null) body['content'] = content;
        if (evidenceUrl != null) body['evidenceUrl'] = evidenceUrl.trim();
        if (handledBy != null) body['handledBy'] = handledBy;
        if (handledAt != null) body['handledAt'] = handledAt.toIso8601String();
        if (adminNote != null) body['adminNote'] = adminNote;

        await _apiService.put(
          endpoint: endpoint,
          body: body,
        );
      },
      'Lỗi khi cập nhật report',
    );
  }

  // DELETE /api/Report/{id} - Xóa report
  Future<void> deleteReport(String id) async {
    return _handleApi(
      () async {
        final endpoint = ApiConstants.reportByIdEndpoint.replaceFirst('{id}', id);
        await _apiService.delete(endpoint: endpoint);
      },
      'Lỗi khi xóa report',
    );
  }
}

