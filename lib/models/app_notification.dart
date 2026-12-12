import 'package:cloud_firestore/cloud_firestore.dart';

class AppNotification {
  final String id;
  final String recipientId;
  final String incidentId;
  final String incidentTitle;
  final String location;
  final String senderId;
  final String senderName;
  final String type;
  final String title;
  final String message;
  final String actionStatus; // pending, confirmed, not_fixed, none
  final bool isRead;
  final DateTime createdAt;

  const AppNotification({
    required this.id,
    required this.recipientId,
    required this.incidentId,
    required this.incidentTitle,
    this.location = '',
    required this.senderId,
    required this.senderName,
    required this.type,
    required this.title,
    required this.message,
    this.actionStatus = 'pending',
    this.isRead = false,
    required this.createdAt,
  });

  bool get needsReporterConfirmation =>
      type == 'report_resolved' && actionStatus == 'pending';

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    DateTime parseDate(dynamic value) {
      if (value is Timestamp) return value.toDate();
      if (value is String && value.isNotEmpty) {
        return DateTime.tryParse(value) ?? DateTime.now();
      }
      return DateTime.now();
    }

    return AppNotification(
      id: json['id'] as String? ?? '',
      recipientId: json['recipientId'] as String? ?? '',
      incidentId: json['incidentId'] as String? ?? '',
      incidentTitle: json['incidentTitle'] as String? ?? '',
      location: json['location'] as String? ?? '',
      senderId: json['senderId'] as String? ?? '',
      senderName: json['senderName'] as String? ?? 'CampusCare System',
      type: json['type'] as String? ?? 'status_updated',
      title: json['title'] as String? ?? 'Facility Update',
      message: json['message'] as String? ?? '',
      actionStatus: json['actionStatus'] as String? ?? 'none',
      isRead: json['isRead'] as bool? ?? false,
      createdAt: parseDate(json['createdAt']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'recipientId': recipientId,
      'incidentId': incidentId,
      'incidentTitle': incidentTitle,
      'location': location,
      'senderId': senderId,
      'senderName': senderName,
      'type': type,
      'title': title,
      'message': message,
      'actionStatus': actionStatus,
      'isRead': isRead,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}
