import 'package:flutter/material.dart';
import 'package:job_connect/config/error/server_exception.dart';
import 'package:job_connect/features/mini_social/model/job_fraud_detection_model.dart';
import 'package:job_connect/features/mini_social/service/job_fraud_detection_service.dart';

class JobFraudDetectionViewModel extends ChangeNotifier {
  final JobFraudDetectionService _service = JobFraudDetectionService();

  // STATE
  bool _isLoading = false;
  String? _errorMessage;
  JobFraudPredictionResponse? _lastPrediction;

  // GETTERS
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  JobFraudPredictionResponse? get lastPrediction => _lastPrediction;
  String get resultType => _lastPrediction?.resultType ?? 'normal';
  double get fakeProbability => _lastPrediction?.fakeProbability ?? 0.0;
  List<String> get fraudKeywords => _lastPrediction?.foundFraudKeywords ?? [];
  List<String> get legitKeywords => _lastPrediction?.foundLegitKeywords ?? [];

  // PRIVATE SET STATE
  void _setState({
    bool? isLoading,
    String? errorMessage,
    JobFraudPredictionResponse? lastPrediction,
  }) {
    _isLoading = isLoading ?? _isLoading;
    _errorMessage = errorMessage;
    _lastPrediction = lastPrediction;
    notifyListeners();
  }

  // PREDICT FRAUD
  Future<JobFraudPredictionResponse?> predictFraud(String text) async {
    if (text.trim().isEmpty) {
      _setState(errorMessage: 'Văn bản không được để trống');
      return null;
    }

    _setState(isLoading: true, errorMessage: null, lastPrediction: null);

    try {
      final result = await _service.predictFraud(text: text);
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

