class ReportTypeModel {
  final int reportTypeId;
  final String name;
  final String? description;
  final DateTime? createdDate;

  ReportTypeModel({
    required this.reportTypeId,
    required this.name,
    this.description,
    this.createdDate,
  });

  factory ReportTypeModel.fromJson(Map<String, dynamic> json) {
    return ReportTypeModel(
      reportTypeId: json['reportTypeId'] is int 
          ? json['reportTypeId'] 
          : int.tryParse(json['reportTypeId']?.toString() ?? '0') ?? 0,
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString(),
      createdDate: json['createdDate'] != null
          ? DateTime.tryParse(json['createdDate'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'reportTypeId': reportTypeId,
      'name': name,
      'description': description,
      if (createdDate != null) 'createdDate': createdDate!.toIso8601String(),
    };
  }
}

