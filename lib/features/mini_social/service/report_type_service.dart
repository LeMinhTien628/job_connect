import 'package:job_connect/api/api_response_parser.dart';
import 'package:job_connect/config/constant/api_constants.dart';
import 'package:job_connect/config/enum/server_exception_type.dart';
import 'package:job_connect/config/error/server_exception.dart';
import 'package:job_connect/config/services/api_service.dart';
import 'package:job_connect/features/mini_social/model/report_type_model.dart';

class ReportTypeService {
  final ApiService _apiService;

  ReportTypeService() : _apiService = ApiService();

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

  // GET /api/ReportType - Lấy tất cả report types
  Future<List<ReportTypeModel>> getAllReportTypes() async {
    return _handleApi(
      () async {
        final res = await _apiService.get(endpoint: ApiConstants.reportTypeEndpoint);
        return ApiResponseParser.parseList(
          res: res,
          fromJson: (json) => ReportTypeModel.fromJson(json),
          errorMsg: 'Phản hồi không hợp lệ từ API (report types)',
        );
      },
      'Lỗi khi tải danh sách report types',
    );
  }

  // GET /api/ReportType/{id} - Lấy report type theo ID
  Future<ReportTypeModel> getReportTypeById(int id) async {
    return _handleApi(
      () async {
        final endpoint = ApiConstants.reportTypeByIdEndpoint.replaceFirst('{id}', id.toString());
        final res = await _apiService.get(endpoint: endpoint);
        return ApiResponseParser.parseObject(
          res: res,
          fromJson: (json) => ReportTypeModel.fromJson(json),
          errorMsg: 'Phản hồi không hợp lệ từ API (report type by id)',
        );
      },
      'Lỗi khi tải report type',
    );
  }
}

