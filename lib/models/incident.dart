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
  final String reporterRole;
  final bool isMyReport;
  final bool isAnonymous;
  String assignedTech;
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
    required this.reporterRole,
    this.isMyReport = false,
    this.isAnonymous = false,
    required this.assignedTech,
    required this.timeAgo,
    required this.createdTime,
    this.equipmentTag = 'CICT-FAC-GEN',
    this.hardwareModel = 'Standard Facility Fixture',
    required this.timeline,
    this.partsUsed = const [],
    this.starRating,
    this.feedbackComment,
  });

  static List<IncidentReport> sampleData() {
    return [
      IncidentReport(
        id: 'TR-2025-084',
        title: 'Server Room Split-Type AC Unit #1 Leakage',
        description:
            'Condensate drip tray overflowing near the primary rack switchboard. Puddle forming under cabinet #2. Risk of electrical hazard to servers.',
        location: 'CICT Building • 2nd Flr, Server Room (SR-201)',
        floor: '2nd Floor',
        room: 'Server Room (SR-201)',
        fixture: 'AC Unit #1 / West Wall',
        category: 'HVAC / Aircon',
        status: IncidentStatus.inProgress,
        urgency: UrgencyLevel.urgent,
        reportedBy: 'Mark Joshua',
        reporterRole: 'Student • BSIT-3B',
        isMyReport: true,
        assignedTech: 'Engr. Arnel Santos',
        timeAgo: '1h ago',
        createdTime: 'Oct 24, 2025 • 08:30 AM',
        equipmentTag: 'CICT-HVAC-014',
        hardwareModel: 'Carrier Inverter 2.5HP High-Wall',
        partsUsed: ['5/8" PVC Drain Pipe (1.5m)', 'Heavy Duty Cable Ties (x4)'],
        timeline: [
          const TimelineStep(
            stepNumber: 1,
            title: 'Ticket Created',
            timestamp: 'Today, 08:30 AM',
            description: 'Incident logged via CampusCare Mobile app with 2 attached photo diagnostics.',
            actor: 'Mark Joshua',
            isCompleted: true,
          ),
          const TimelineStep(
            stepNumber: 2,
            title: 'Report Validated',
            timestamp: 'Today, 08:38 AM',
            description: 'Hazard potential for server equipment confirmed. Expedited protocol triggered.',
            actor: "CICT Admin Dean's Office",
            isCompleted: true,
          ),
          const TimelineStep(
            stepNumber: 3,
            title: 'Dispatch Assigned',
            timestamp: 'Today, 08:45 AM',
            description: 'Ticket routed to HVAC specialist Engr. Arnel Santos with Priority 1 clearance.',
            actor: 'CICT Facility Coordinator',
            isCompleted: true,
          ),
          const TimelineStep(
            stepNumber: 4,
            title: 'On-Site Resolution',
            timestamp: 'Today, 09:45 AM',
            description: 'Vacuum pump engaged. Purging slime blockage from 3/4 PVC condensation drain. Checking refrigerant pressure gauge.',
            actor: 'Engr. Arnel Santos',
            isCompleted: false,
            isCurrent: true,
          ),
        ],
      ),
      IncidentReport(
        id: 'TR-2025-091',
        title: 'Ceiling Projector Blinking & Overheating',
        description:
            'Lamp shuts off after 7 minutes of projection during IT304 lectures. Filter needs descaling or bulb replacement.',
        location: 'CICT RM 302 • Multimedia Lab',
        floor: '3rd Floor',
        room: 'Multimedia Lab (RM 302)',
        fixture: 'Ceiling Mount #01',
        category: 'Projector / AV',
        status: IncidentStatus.inProgress,
        urgency: UrgencyLevel.urgent,
        reportedBy: 'Prof. R. Molina',
        reporterRole: 'Faculty • CICT',
        isMyReport: false,
        assignedTech: 'Engr. Arnel Santos',
        timeAgo: '25m ago',
        createdTime: 'Today, 09:15 AM',
        equipmentTag: 'CICT-AV-302',
        hardwareModel: 'Epson PowerLite 1080p',
        timeline: [
          const TimelineStep(
            stepNumber: 1,
            title: 'Ticket Created',
            timestamp: 'Today, 09:15 AM',
            description: 'Midterm exams in progress, presentation cutoff risk.',
            actor: 'Prof. R. Molina',
            isCompleted: true,
          ),
          const TimelineStep(
            stepNumber: 2,
            title: 'Technician Dispatched',
            timestamp: 'Today, 09:20 AM',
            description: 'Engr. Arnel Santos arrived on-site with replacement lamp unit.',
            actor: 'Facilities Unit',
            isCompleted: false,
            isCurrent: true,
          ),
        ],
      ),
      IncidentReport(
        id: 'TR-2025-078',
        title: 'Broken Door Hinge & Lock Jammed',
        description:
            'Heavy-duty brass cylinder lock jammed. Hinge re-anchored with masonry bolts.',
        location: 'CICT RM 104 • Faculty Office',
        floor: '1st Floor',
        room: 'Faculty Office (RM 104)',
        fixture: 'Main Entry Door',
        category: 'Furniture / Lock',
        status: IncidentStatus.resolved,
        urgency: UrgencyLevel.medium,
        reportedBy: 'Dean CICT',
        reporterRole: 'Administration',
        isMyReport: false,
        assignedTech: 'Engr. Arnel Santos',
        timeAgo: 'Yesterday',
        createdTime: 'Yesterday, 02:00 PM',
        equipmentTag: 'CICT-SEC-104',
        hardwareModel: 'Yale Commercial Deadbolt & Steel Hinges',
        partsUsed: ['Heavy Duty Brass Cylinder', 'Masonry Fasteners'],
        starRating: 5,
        feedbackComment: 'Prompt and safe repair. Lock works smoothly now!',
        timeline: [
          const TimelineStep(
            stepNumber: 1,
            title: 'Ticket Created',
            timestamp: 'Yesterday, 02:00 PM',
            description: 'Door unable to lock securely.',
            actor: 'Dean CICT',
            isCompleted: true,
          ),
          const TimelineStep(
            stepNumber: 2,
            title: 'Completed & Signed Off',
            timestamp: 'Yesterday, 04:30 PM',
            description: 'Hardware replaced and approved by Dept Chair.',
            actor: 'Engr. Arnel Santos',
            isCompleted: true,
          ),
        ],
      ),
      IncidentReport(
        id: 'TR-2025-065',
        title: 'Flickering Fluorescent Tube 4',
        description:
            'Strobe effect above workstation 18-22 causing eye strain during programming laboratory classes.',
        location: 'CICT 3F • Computer Lab 4',
        floor: '3rd Floor',
        room: 'Computer Lab 4 (RM 305)',
        fixture: 'Lighting Row 2, Tube 4',
        category: 'Lighting / Power',
        status: IncidentStatus.inProgress,
        urgency: UrgencyLevel.low,
        reportedBy: 'Lab Custodian',
        reporterRole: 'Staff',
        isMyReport: false,
        assignedTech: 'Tech. Jun Ramos',
        timeAgo: '3h ago',
        createdTime: 'Today, 07:00 AM',
        equipmentTag: 'CICT-ELEC-305',
        hardwareModel: 'Philips LED T8 18W',
        timeline: [
          const TimelineStep(
            stepNumber: 1,
            title: 'Ticket Created',
            timestamp: 'Today, 07:00 AM',
            description: 'Reported during morning laboratory inspection.',
            actor: 'Lab Custodian',
            isCompleted: true,
          ),
        ],
      ),
    ];
  }
}

