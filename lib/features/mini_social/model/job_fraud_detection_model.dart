class JobFraudPredictionRequest {
  final String text;

  JobFraudPredictionRequest({
    required this.text,
  });

  Map<String, dynamic> toJson() {
    return {
      'Text': text,
    };
  }
}

class JobFraudPredictionResponse {
  final double fakeProbability;
  final List<String> foundFraudKeywords;
  final List<String> foundLegitKeywords;
  final String prediction;

  JobFraudPredictionResponse({
    required this.fakeProbability,
    required this.foundFraudKeywords,
    required this.foundLegitKeywords,
    required this.prediction,
  });

  factory JobFraudPredictionResponse.fromJson(Map<String, dynamic> json) {
    // Hỗ trợ cả PascalCase và snake_case từ API
    final fakeProbRaw = json['fake_Probability'] ?? json['Fake_Probability'];
    final fraudKeywordsRaw = json['found_Fraud_Keywords'] ?? json['Found_Fraud_Keywords'];
    final legitKeywordsRaw = json['found_Legit_Keywords'] ?? json['Found_Legit_Keywords'];
    final predictionRaw = json['prediction'] ?? json['Prediction'];
    
    // fake_Probability có thể là phần trăm (0-100) hoặc tỷ lệ (0-1)
    // Nếu > 1 thì là phần trăm, chia cho 100 để chuyển về tỷ lệ
    double fakeProb = (fakeProbRaw as num?)?.toDouble() ?? 0.0;
    if (fakeProb > 1.0) {
      fakeProb = fakeProb / 100.0; // Chuyển từ phần trăm sang tỷ lệ
    }
    
    return JobFraudPredictionResponse(
      fakeProbability: fakeProb,
      foundFraudKeywords: (fraudKeywordsRaw as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      foundLegitKeywords: (legitKeywordsRaw as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      prediction: predictionRaw as String? ?? '',
    );
  }

  // Helper methods để xác định trạng thái
  String get resultType {
    if (fakeProbability >= 0.7) return 'scam';
    if (fakeProbability >= 0.4) return 'suspicious';
    if (fakeProbability >= 0.2) return 'normal';
    return 'good';
  }

  bool get isScam => fakeProbability >= 0.7;
  bool get isSuspicious => fakeProbability >= 0.4 && fakeProbability < 0.7;
}

