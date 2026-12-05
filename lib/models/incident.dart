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
  final String assignedTechId;
  final String timeAgo;
  final String createdTime;
  final String equipmentTag;
  final String hardwareModel;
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
    required this.timeline,
    this.partsUsed = const [],
    this.starRating,
    this.feedbackComment,
  });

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
      reportedBy: json['reportedBy'] as String? ?? '',
      reporterId: json['reporterId'] as String? ?? '',
      reporterRole: json['reporterRole'] as String? ?? '',
      isMyReport: json['isMyReport'] as bool? ?? false,
      isAnonymous: json['isAnonymous'] as bool? ?? false,
      assignedTech: json['assignedTech'] as String? ?? '',
      assignedTechId: json['assignedTechId'] as String? ?? '',
      timeAgo: json['timeAgo'] as String? ?? '',
      createdTime: json['createdTime'] as String? ?? '',
      equipmentTag: json['equipmentTag'] as String? ?? 'CICT-FAC-GEN',
      hardwareModel: json['hardwareModel'] as String? ?? 'Standard Facility Fixture',
      timeline: <TimelineStep>[],
      partsUsed: (json['partsUsed'] as List<dynamic>?)?.cast<String>() ?? const [],
      starRating: json['starRating'] as int?,
      feedbackComment: json['feedbackComment'] as String?,
    );
  }

}

