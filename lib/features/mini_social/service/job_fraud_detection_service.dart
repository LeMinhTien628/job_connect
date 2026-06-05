import 'package:job_connect/api/api_response_parser.dart';
import 'package:job_connect/config/constant/api_constants.dart';
import 'package:job_connect/config/enum/server_exception_type.dart';
import 'package:job_connect/config/error/server_exception.dart';
import 'package:job_connect/config/services/api_service.dart';
import 'package:job_connect/features/mini_social/model/job_fraud_detection_model.dart';

class JobFraudDetectionService {
  final ApiService _apiService;

  JobFraudDetectionService() : _apiService = ApiService();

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

  /// POST /api/JobFraudDetection/predict - Phát hiện tin tuyển dụng giả mạo
  Future<JobFraudPredictionResponse> predictFraud({
    required String text,
  }) async {
    return _handleApi(
      () async {
        final request = JobFraudPredictionRequest(text: text);
        final res = await _apiService.post(
          endpoint: ApiConstants.jobFraudDetectionPredictEndpoint,
          body: request.toJson(),
        );
        return ApiResponseParser.parseObject(
          res: res,
          fromJson: (json) => JobFraudPredictionResponse.fromJson(json),
          errorMsg: 'Phản hồi không hợp lệ từ API (phát hiện tin tuyển dụng giả mạo)',
        );
      },
      'Lỗi khi phát hiện tin tuyển dụng giả mạo',
    );
  }
}

