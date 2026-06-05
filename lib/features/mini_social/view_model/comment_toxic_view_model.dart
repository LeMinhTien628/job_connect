import 'package:flutter/material.dart';
import 'package:job_connect/config/error/server_exception.dart';
import 'package:job_connect/features/mini_social/model/comment_toxic_model.dart';
import 'package:job_connect/features/mini_social/service/comment_toxic_service.dart';

class CommentToxicViewModel extends ChangeNotifier {
  final CommentToxicService _service = CommentToxicService();

  // STATE
  bool _isLoading = false;
  String? _errorMessage;
  CommentToxicPredictionResponse? _lastPrediction;

  // GETTERS
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  CommentToxicPredictionResponse? get lastPrediction => _lastPrediction;
  bool get isToxic => _lastPrediction?.isToxic ?? false;
  double get confidence => _lastPrediction?.confidence ?? 0.0;

  // PRIVATE SET STATE
  void _setState({
    bool? isLoading,
    String? errorMessage,
    CommentToxicPredictionResponse? lastPrediction,
  }) {
    _isLoading = isLoading ?? _isLoading;
    _errorMessage = errorMessage;
    _lastPrediction = lastPrediction;
    notifyListeners();
  }

  // PREDICT TOXIC
  Future<CommentToxicPredictionResponse?> predictToxic(String text) async {
    if (text.trim().isEmpty) {
      _setState(errorMessage: 'Văn bản không được để trống');
      return null;
    }

    _setState(isLoading: true, errorMessage: null, lastPrediction: null);

    try {
      final result = await _service.predictToxic(text: text);
      _setState(isLoading: false, lastPrediction: result);
      return result;
    } on ServerException catch (e) {
      _setState(isLoading: false, errorMessage: e.err);
      return null;
    } catch (e) {
      _setState(isLoading: false, errorMessage: e.toString());
      return null;
    }
  }

  // CLEAR STATE
  void clear() {
    _setState(
      isLoading: false,
      errorMessage: null,
      lastPrediction: null,
    );
  }
}

