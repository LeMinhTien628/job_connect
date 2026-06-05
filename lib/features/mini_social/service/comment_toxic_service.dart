import 'package:job_connect/api/api_response_parser.dart';
import 'package:job_connect/config/constant/api_constants.dart';
import 'package:job_connect/config/enum/server_exception_type.dart';
import 'package:job_connect/config/error/server_exception.dart';
import 'package:job_connect/config/services/api_service.dart';
import 'package:job_connect/features/mini_social/model/comment_toxic_model.dart';

class CommentToxicService {
  final ApiService _apiService;

  CommentToxicService() : _apiService = ApiService();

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

  /// POST /api/CommentToxic/predict - Phát hiện bình luận độc hại
  Future<CommentToxicPredictionResponse> predictToxic({
    required String text,
  }) async {
    return _handleApi(
      () async {
        final request = CommentToxicPredictionRequest(text: text);
        final res = await _apiService.post(
          endpoint: ApiConstants.commentToxicPredictEndpoint,
          body: request.toJson(),
        );
        return ApiResponseParser.parseObject(
          res: res,
          fromJson: (json) => CommentToxicPredictionResponse.fromJson(json),
          errorMsg: 'Phản hồi không hợp lệ từ API (phát hiện bình luận độc hại)',
        );
      },
      'Lỗi khi phát hiện bình luận độc hại',
    );
  }
}

