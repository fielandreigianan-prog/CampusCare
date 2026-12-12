import 'package:cloud_firestore/cloud_firestore.dart';

enum IncidentStatus {
  pending,
  inProgress,
  resolved,
}

enum UrgencyLevel {
  low,
  medium,
  urgent,
}

class TimelineStep {
  final int stepNumber;
  final String title;
  final String timestamp;
  final String description;
  final String actor;
  final bool isCompleted;
  final bool isCurrent;

  const TimelineStep({
    required this.stepNumber,
    required this.title,
    required this.timestamp,
    required this.description,
    required this.actor,
    this.isCompleted = false,
    this.isCurrent = false,
  });
}

class IncidentReport {
  final String id;
  final String title;
  final String description;
  final String location;
  final String floor;
  final String room;
  final String? fixture;
  final String category;
  IncidentStatus status;
  final UrgencyLevel urgency;
  final String reportedBy;
  final String reporterId;
  final String reporterRole;
  final bool isMyReport;
  final bool isAnonymous;
  String assignedTech;
  String assignedTechId;
  final String timeAgo;
  final String createdTime;
  final String equipmentTag;
  final String hardwareModel;
  final String? imageUrl;
  String verificationStatus; // none, awaitingConfirmation, confirmed, needsFollowUp
  String? resolutionNotes;
  String? reporterFeedback;
  DateTime? resolvedAt;
  final List<TimelineStep> timeline;
  final List<String> partsUsed;
  int? starRating;
  String? feedbackComment;

  IncidentReport({
    required this.id,
    required this.title,
    required this.description,
    required this.location,
    required this.floor,
    required this.room,
    this.fixture,
    required this.category,
    required this.status,
    required this.urgency,
    required this.reportedBy,
    this.reporterId = '',
    required this.reporterRole,
    this.isMyReport = false,
    this.isAnonymous = false,
    required this.assignedTech,
    this.assignedTechId = '',
    required this.timeAgo,
    required this.createdTime,
    this.equipmentTag = 'CICT-FAC-GEN',
    this.hardwareModel = 'Standard Facility Fixture',
    this.imageUrl,
    this.verificationStatus = 'none',
    this.resolutionNotes,
    this.reporterFeedback,
    this.resolvedAt,
    required this.timeline,
    this.partsUsed = const [],
    this.starRating,
    this.feedbackComment,
  });

  DateTime? get createdDateTime => DateTime.tryParse(createdTime);

  bool get isResolvedToday {
    if (status != IncidentStatus.resolved) return false;
    final dt = resolvedAt ?? createdDateTime;
    if (dt == null) return false;
    final now = DateTime.now();
    return dt.year == now.year && dt.month == now.month && dt.day == now.day;
  }

  String get formattedSubmissionDate {
    final dt = createdDateTime;
    if (dt == null) {
      return createdTime.isNotEmpty ? createdTime : timeAgo;
    }
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final minute = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return '${months[dt.month - 1]} ${dt.day}, ${dt.year} • $hour:$minute $period';
  }

  String get displayTimeAgo {
    final dt = createdDateTime;
    if (dt == null) return timeAgo;
    final diff = DateTime.now().difference(dt);
    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays == 1) return 'Yesterday';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return formattedSubmissionDate;
  }

  String get statusLabel {
    switch (status) {
      case IncidentStatus.pending:
        if (verificationStatus == 'needsFollowUp') {
          return 'Follow-Up Needed';
        }
        return 'Pending';
      case IncidentStatus.inProgress:
        if (verificationStatus == 'needsFollowUp') {
          return 'Follow-Up Needed';
        }
        return 'In Progress';
      case IncidentStatus.resolved:
        if (verificationStatus == 'confirmed') {
          return 'Verified Resolved';
        }
        if (verificationStatus == 'awaitingConfirmation') {
          return 'Resolved • Awaiting Confirmation';
        }
        return 'Resolved';
    }
  }

  String get urgencyLabel {
    switch (urgency) {
      case UrgencyLevel.urgent:
        return 'Urgent';
      case UrgencyLevel.medium:
        return 'Medium';
      case UrgencyLevel.low:
        return 'Low';
    }
  }

  factory IncidentReport.fromJson(Map<String, dynamic> json) {
    IncidentStatus readStatus() {
      try {
        return IncidentStatus.values.byName(json['status'] as String);
      } catch (_) {
        return IncidentStatus.pending;
      }
    }

    UrgencyLevel readUrgency() {
      try {
        return UrgencyLevel.values.byName(json['urgency'] as String);
      } catch (_) {
        return UrgencyLevel.medium;
      }
    }

    DateTime? readDate(dynamic value) {
      if (value is Timestamp) return value.toDate();
      if (value is String && value.isNotEmpty) return DateTime.tryParse(value);
      return null;
    }

    return IncidentReport(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      location: json['location'] as String? ?? '',
      floor: json['floor'] as String? ?? '',
      room: json['room'] as String? ?? '',
      fixture: json['fixture'] as String?,
      category: json['category'] as String? ?? '',
      status: readStatus(),
      urgency: readUrgency(),
      reportedBy: json['reportedBy'] as String? ?? 'Reporter',
      reporterId: json['reporterId'] as String? ?? '',
      reporterRole: json['reporterRole'] as String? ?? 'student',
      isMyReport: json['isMyReport'] as bool? ?? false,
      isAnonymous: json['isAnonymous'] as bool? ?? false,
      assignedTech: json['assignedTech'] as String? ?? '',
      assignedTechId: json['assignedTechId'] as String? ?? '',
      timeAgo: json['timeAgo'] as String? ?? '',
      createdTime: json['createdTime'] as String? ?? '',
      equipmentTag: json['equipmentTag'] as String? ?? 'CICT-FAC-GEN',
      hardwareModel: json['hardwareModel'] as String? ?? 'Standard Facility Fixture',
      imageUrl: json['imageUrl'] as String?,
      verificationStatus: json['verificationStatus'] as String? ?? 'none',
      resolutionNotes: json['resolutionNotes'] as String?,
      reporterFeedback: json['reporterFeedback'] as String?,
      resolvedAt: readDate(json['resolvedAt']),
      timeline: <TimelineStep>[],
      partsUsed: List<String>.from(
        (json['partsUsed'] as List<dynamic>?)?.cast<String>() ?? const [],
      ),
      starRating: json['starRating'] as int?,
      feedbackComment: json['feedbackComment'] as String?,
    );
  }
}
