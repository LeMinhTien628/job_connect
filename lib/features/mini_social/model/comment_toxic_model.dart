class CommentToxicPredictionRequest {
  final String text;

  CommentToxicPredictionRequest({
    required this.text,
  });

  Map<String, dynamic> toJson() {
    return {
      'Text': text,
    };
  }
}

class CommentToxicPredictionResponse {
  final double confidence;
  final String predictedLabel;

  CommentToxicPredictionResponse({
    required this.confidence,
    required this.predictedLabel,
  });

  factory CommentToxicPredictionResponse.fromJson(Map<String, dynamic> json) {
    return CommentToxicPredictionResponse(
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0.0,
      predictedLabel: json['predicted_label'] as String? ?? '',
    );
  }

  bool get isToxic {
    final label = predictedLabel.toLowerCase().trim();
    
    // Kiểm tra nếu label là tích cực/positive → KHÔNG độc hại
    final isPositive = label == 'tích cực' || 
                       label == 'positive' ||
                       label.contains('tích cực') ||
                       label.contains('positive');
    
    if (isPositive) {
      return false; // Nếu label là tích cực, không bao giờ coi là độc hại
    }
    
    // Kiểm tra nếu label là độc hại/toxic hoặc tiêu cực/negative → CHẶN
    final isToxicByLabel = label == 'toxic' || 
                           label == 'true' || 
                           label == 'độc hại' ||
                           label == 'tiêu cực' ||
                           label == 'negative' ||
                           label.contains('độc hại') ||
                           label.contains('toxic') ||
                           label.contains('tiêu cực') ||
                           label.contains('negative');
    
    // Chặn nếu label là độc hại/toxic/tiêu cực/negative VÀ confidence đủ cao (> 0.5)
    // Confidence cao khi label là tích cực có nghĩa là model chắc chắn comment là tích cực, không phải độc hại
    return isToxicByLabel && confidence > 0.5;
  }

  /// Kiểm tra xem comment có phải là tiêu cực (negative) không
  bool get isNegative {
    final label = predictedLabel.toLowerCase().trim();
    return label == 'tiêu cực' || 
           label == 'negative' ||
           label.contains('tiêu cực') ||
           label.contains('negative');
  }

  /// Kiểm tra xem comment có phải là độc hại (toxic) không
  bool get isToxicOnly {
    final label = predictedLabel.toLowerCase().trim();
    return label == 'toxic' || 
           label == 'true' || 
           label == 'độc hại' ||
           label.contains('độc hại') ||
           label.contains('toxic');
  }
}

