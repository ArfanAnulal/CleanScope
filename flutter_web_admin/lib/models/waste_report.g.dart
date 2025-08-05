// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'waste_report.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

WasteReport _$WasteReportFromJson(Map<String, dynamic> json) => WasteReport(
      id: (json['id'] as num).toInt(),
      reporterId: (json['reporterId'] as num).toInt(),
      reporterName: json['reporterName'] as String,
      imageUrl: json['imageUrl'] as String,
      longitude: (json['longitude'] as num).toDouble(),
      latitude: (json['latitude'] as num).toDouble(),
      status: json['status'] as String,
      reportedAt: DateTime.parse(json['reportedAt'] as String),
      resolvedAt: json['resolvedAt'] == null
          ? null
          : DateTime.parse(json['resolvedAt'] as String),
    );

Map<String, dynamic> _$WasteReportToJson(WasteReport instance) =>
    <String, dynamic>{
      'id': instance.id,
      'reporterId': instance.reporterId,
      'reporterName': instance.reporterName,
      'imageUrl': instance.imageUrl,
      'longitude': instance.longitude,
      'latitude': instance.latitude,
      'status': instance.status,
      'reportedAt': instance.reportedAt.toIso8601String(),
      'resolvedAt': instance.resolvedAt?.toIso8601String(),
    };
