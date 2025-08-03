import 'package:json_annotation/json_annotation.dart';

part 'waste_report.g.dart';

@JsonSerializable()
class WasteReport {
  final int id;
  final int reporterId;
  final String reporterName;
  final String imageUrl;
  final double longitude;
  final double latitude;
  final String status;
  final DateTime reportedAt;
  final DateTime? resolvedAt;

  WasteReport({
    required this.id,
    required this.reporterId,
    required this.reporterName,
    required this.imageUrl,
    required this.longitude,
    required this.latitude,
    required this.status,
    required this.reportedAt,
    this.resolvedAt,
  });

  factory WasteReport.fromJson(Map<String, dynamic> json) => _$WasteReportFromJson(json);
  Map<String, dynamic> toJson() => _$WasteReportToJson(this);

  // Helper method to get status color
  String get statusColor {
    switch (status) {
      case 'Reported':
        return 'red';
      case 'In Progress':
        return 'yellow';
      case 'Resolved':
        return 'green';
      default:
        return 'red';
    }
  }
}