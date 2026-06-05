import 'package:job_connect/features/mini_social/model/report_type_model.dart';

class ReportModel {
  final String reportId;
  final String userId;
  final String targetType;
  final String targetId;
  final int reportTypeId;
  final String? title;
  final String? content;
  final String status;
  final String? severity;
  final String evidenceUrl;
  final String? handledBy;
  final DateTime? handledAt;
  final String? adminNote;
  final DateTime createdAt;
  final DateTime updatedAt;
  final ReportTypeModel? reportType;

  ReportModel({
    required this.reportId,
    required this.userId,
    required this.targetType,
    required this.targetId,
    required this.reportTypeId,
    this.title,
    this.content,
    required this.status,
    this.severity,
    required this.evidenceUrl,
    this.handledBy,
    this.handledAt,
    this.adminNote,
    required this.createdAt,
    required this.updatedAt,
    this.reportType,
  });

  factory ReportModel.fromJson(Map<String, dynamic> json) {
    return ReportModel(
      reportId: json['reportId']?.toString() ?? '',
      userId: json['userId']?.toString() ?? '',
      targetType: json['targetType']?.toString() ?? '',
      targetId: json['targetId']?.toString() ?? '',
      reportTypeId: json['reportTypeId'] is int
          ? json['reportTypeId']
          : int.tryParse(json['reportTypeId']?.toString() ?? '0') ?? 0,
      title: json['title']?.toString(),
      content: json['content']?.toString(),
      status: json['status']?.toString() ?? 'pending',
      severity: json['severity']?.toString(),
      evidenceUrl: json['evidenceUrl']?.toString() ?? '',
      handledBy: json['handledBy']?.toString(),
      handledAt: json['handledAt'] != null
          ? DateTime.tryParse(json['handledAt'].toString())
          : null,
      adminNote: json['adminNote']?.toString(),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
      reportType: json['reportType'] != null
          ? ReportTypeModel.fromJson(json['reportType'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'reportId': reportId,
      'userId': userId,
      'targetType': targetType,
      'targetId': targetId,
      'reportTypeId': reportTypeId,
      'title': title,
      'content': content,
      'status': status,
      'severity': severity,
      'evidenceUrl': evidenceUrl,
      'handledBy': handledBy,
      'handledAt': handledAt?.toIso8601String(),
      'adminNote': adminNote,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      if (reportType != null) 'reportType': reportType!.toJson(),
    };
  }

  // Helper method để tạo CreateReportDto
  Map<String, dynamic> toCreateDto() {
    return {
      'userId': userId,
      'reportTypeId': reportTypeId,
      'targetType': targetType,
      'targetId': targetId,
      'title': title,
      'content': content,
      'status': status,
      'severity': severity ?? 'low',
      'evidenceUrl': evidenceUrl,
    };
  }
}

