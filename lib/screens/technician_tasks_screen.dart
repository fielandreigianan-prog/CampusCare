import 'package:flutter/material.dart';
import '../models/app_notification.dart';
import '../models/incident.dart';
import '../models/user.dart';
import '../services/firestore_service.dart';
import '../theme/app_colors.dart';
import 'ticket_details_screen.dart';

class TechnicianTasksScreen extends StatefulWidget {
  final AppUser? user;
  final List<IncidentReport> incidents;
  final List<AppNotification> notifications;
  final Future<void> Function(IncidentReport) onIncidentUpdated;

  const TechnicianTasksScreen({
    super.key,
    this.user,
    required this.incidents,
    this.notifications = const [],
    required this.onIncidentUpdated,
  });

  @override
  State<TechnicianTasksScreen> createState() => _TechnicianTasksScreenState();
}

class _TechnicianTasksScreenState extends State<TechnicianTasksScreen> {
  bool _isOnDuty = true;
  String _activeTab = 'all'; // all, urgent, progress, completed

  List<IncidentReport> get _filteredTasks {
    switch (_activeTab) {
      case 'urgent':
        return widget.incidents
            .where((i) =>
                i.urgency == UrgencyLevel.urgent &&
                i.status != IncidentStatus.resolved)
            .toList();
      case 'progress':
        return widget.incidents
            .where((i) => i.status == IncidentStatus.inProgress)
            .toList();
      case 'completed':
        return widget.incidents.where((i) => i.isResolvedToday).toList();
      default:
        return widget.incidents;
    }
  }

  Future<void> _startTask(IncidentReport incident) async {
    final previousStatus = incident.status;
    final previousTech = incident.assignedTech;
    final previousTechId = incident.assignedTechId;

    setState(() {
      incident.status = IncidentStatus.inProgress;
      if (widget.user != null) {
        incident.assignedTechId = widget.user!.id;
        incident.assignedTech = widget.user!.name;
      }
    });

    try {
      await widget.onIncidentUpdated(incident);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.primary,
          content: Text('Started repair on #${incident.id} (In Progress).'),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        incident.status = previousStatus;
        incident.assignedTech = previousTech;
        incident.assignedTechId = previousTechId;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not start task: $error')),
      );
    }
  }

  void _openNotificationsSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 48,
                    height: 5,
                    decoration: BoxDecoration(
                      color: AppColors.outlineVariant,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Technician Notifications',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(Icons.close_rounded, size: 20),
                    ),
                  ],
                ),
                const Divider(color: AppColors.surfaceContainerHigh),
                if (widget.notifications.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 28),
                    child: Center(
                      child: Column(
                        children: [
                          Icon(Icons.notifications_none_rounded,
                              size: 36, color: AppColors.outline),
                          SizedBox(height: 8),
                          Text(
                            'No notifications yet.',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.onSurface,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Reporter confirmations and follow-up requests will appear here.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 360),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: widget.notifications.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final notif = widget.notifications[index];
                        final isFollowUp = notif.type == 'follow_up_requested';
                        return InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () {
                            if (!notif.isRead) {
                              FirestoreService().markNotificationRead(notif.id);
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: notif.isRead
                                  ? AppColors.surfaceContainerLow
                                  : (isFollowUp
                                      ? AppColors.errorContainer
                                          .withValues(alpha: 0.45)
                                      : AppColors.primaryFixed
                                          .withValues(alpha: 0.35)),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isFollowUp
                                    ? AppColors.error.withValues(alpha: 0.35)
                                    : AppColors.surfaceContainerHigh,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        notif.title,
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: isFollowUp
                                              ? AppColors.error
                                              : AppColors.onSurface,
                                        ),
                                      ),
                                    ),
                                    if (!notif.isRead)
                                      Container(
                                        width: 8,
                                        height: 8,
                                        decoration: BoxDecoration(
                                          color: isFollowUp
                                              ? AppColors.error
                                              : AppColors.primary,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  notif.message,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.onSurfaceVariant,
                                    height: 1.35,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _openStatusBottomSheet(IncidentReport incident) {
    IncidentStatus selectedStatus = incident.status;
    final remarksController = TextEditingController(
      text: incident.resolutionNotes ?? '',
    );
    final List<String> currentParts = List<String>.from(incident.partsUsed);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 12,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 48,
                        height: 5,
                        decoration: BoxDecoration(
                          color: AppColors.outlineVariant,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Update Task Status • #${incident.id}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                incident.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.onSurface,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.of(ctx).pop(),
                          icon: const Icon(
                            Icons.close_rounded,
                            size: 20,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    const Divider(color: AppColors.surfaceContainerHigh),
                    const SizedBox(height: 8),

                    // Stage Selector
                    const Text(
                      'TICKET LIFECYCLE STAGE',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          _buildStageButton(
                            'Pending',
                            selectedStatus == IncidentStatus.pending,
                            () => setSheetState(
                              () => selectedStatus = IncidentStatus.pending,
                            ),
                          ),
                          _buildStageButton(
                            'In Progress',
                            selectedStatus == IncidentStatus.inProgress,
                            () => setSheetState(
                              () => selectedStatus = IncidentStatus.inProgress,
                            ),
                          ),
                          _buildStageButton(
                            'Resolved',
                            selectedStatus == IncidentStatus.resolved,
                            () => setSheetState(
                              () => selectedStatus = IncidentStatus.resolved,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Remarks
                    const Text(
                      'WORK LOG / FIELD REMARKS',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: remarksController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        hintText:
                            'Detailed fault isolation notes, diagnostics...',
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Parts Requisitioned
                    const Text(
                      'PARTS & SUPPLIES USED',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ...currentParts.map(
                          (part) => Chip(
                            backgroundColor: AppColors.surfaceContainer,
                            label: Text(
                              part,
                              style: const TextStyle(fontSize: 12),
                            ),
                            avatar: const Icon(
                              Icons.check,
                              size: 14,
                              color: AppColors.tertiary,
                            ),
                            deleteIcon: const Icon(Icons.close, size: 14),
                            onDeleted: () {
                              setSheetState(() {
                                currentParts.remove(part);
                              });
                            },
                          ),
                        ),
                        ActionChip(
                          backgroundColor: AppColors.primaryFixed,
                          avatar: const Icon(
                            Icons.add,
                            size: 16,
                            color: AppColors.onPrimaryFixed,
                          ),
                          label: const Text(
                            'Add Replaced Part',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.onPrimaryFixed,
                            ),
                          ),
                          onPressed: () {
                            _promptAddPart((newPart) {
                              setSheetState(() {
                                currentParts.add(newPart);
                              });
                            });
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Save CTA
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: () async {
                          final previousStatus = incident.status;
                          final previousVerification =
                              incident.verificationStatus;
                          final previousNotes = incident.resolutionNotes;
                          final previousTech = incident.assignedTech;
                          final previousTechId = incident.assignedTechId;
                          final previousParts = List<String>.from(
                            incident.partsUsed,
                          );

                          setState(() {
                            incident.status = selectedStatus;
                            incident.verificationStatus =
                                selectedStatus == IncidentStatus.resolved
                                    ? 'awaitingConfirmation'
                                    : (incident.verificationStatus ==
                                            'needsFollowUp'
                                        ? 'needsFollowUp'
                                        : 'none');
                            incident.resolutionNotes =
                                remarksController.text.trim();
                            if (widget.user != null) {
                              incident.assignedTechId = widget.user!.id;
                              incident.assignedTech = widget.user!.name;
                            }
                            incident.partsUsed.clear();
                            incident.partsUsed.addAll(currentParts);
                          });

                          try {
                            await widget.onIncidentUpdated(incident);
                            if (!context.mounted) return;
                            Navigator.of(ctx).pop();
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                backgroundColor: selectedStatus ==
                                        IncidentStatus.resolved
                                    ? AppColors.tertiaryDark
                                    : AppColors.primary,
                                content: Text(
                                  selectedStatus == IncidentStatus.resolved
                                      ? 'Report #${incident.id} marked Resolved! Original reporter notified.'
                                      : 'Status updated for #${incident.id}.',
                                ),
                              ),
                            );
                          } catch (error) {
                            if (!mounted) return;
                            setState(() {
                              incident.status = previousStatus;
                              incident.verificationStatus =
                                  previousVerification;
                              incident.resolutionNotes = previousNotes;
                              incident.assignedTech = previousTech;
                              incident.assignedTechId = previousTechId;
                              incident.partsUsed
                                ..clear()
                                ..addAll(previousParts);
                            });
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Could not update task: $error'),
                              ),
                            );
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.tertiaryDark,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Save Update & Sync',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildStageButton(String title, bool isSelected, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.surfaceContainerLowest
                : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color:
                  isSelected ? AppColors.primary : AppColors.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }

  void _promptAddPart(Function(String) onAdded) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          'Add Material/Part',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: 'Enter part description'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (controller.text.trim().isNotEmpty) {
                onAdded(controller.text.trim());
              }
              Navigator.of(ctx).pop();
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  void _openResolutionModal(IncidentReport incident) {
    bool check1 = true;
    bool check2 = true;
    bool check3 = true;
    final notesController = TextEditingController(
      text: incident.resolutionNotes ?? '',
    );

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: AppColors.surfaceContainerLowest,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: Row(
                children: [
                  const Icon(
                    Icons.task_alt_rounded,
                    color: AppColors.tertiary,
                    size: 26,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Mark as Resolved',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          '#${incident.id}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.tertiary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      incident.title,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Confirm completion below. The original reporter will be notified to verify the fix.',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 10),
                    CheckboxListTile(
                      value: check1,
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      activeColor: AppColors.tertiary,
                      title: const Text(
                        'Issue repaired & tested',
                        style: TextStyle(fontSize: 12),
                      ),
                      onChanged: (v) =>
                          setDialogState(() => check1 = v ?? false),
                    ),
                    CheckboxListTile(
                      value: check2,
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      activeColor: AppColors.tertiary,
                      title: const Text(
                        'Operating parameters verified',
                        style: TextStyle(fontSize: 12),
                      ),
                      onChanged: (v) =>
                          setDialogState(() => check2 = v ?? false),
                    ),
                    CheckboxListTile(
                      value: check3,
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      activeColor: AppColors.tertiary,
                      title: const Text(
                        'Work area cleaned and safe',
                        style: TextStyle(fontSize: 12),
                      ),
                      onChanged: (v) =>
                          setDialogState(() => check3 = v ?? false),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: notesController,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        hintText: 'Optional repair summary notes...',
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: (check1 && check2 && check3)
                      ? () async {
                          final previousStatus = incident.status;
                          final previousVerification =
                              incident.verificationStatus;
                          final previousNotes = incident.resolutionNotes;
                          final previousTech = incident.assignedTech;
                          final previousTechId = incident.assignedTechId;

                          setState(() {
                            incident.status = IncidentStatus.resolved;
                            incident.verificationStatus =
                                'awaitingConfirmation';
                            incident.resolutionNotes =
                                notesController.text.trim();
                            incident.resolvedAt = DateTime.now();
                            if (widget.user != null) {
                              incident.assignedTechId = widget.user!.id;
                              incident.assignedTech = widget.user!.name;
                            }
                          });

                          try {
                            await widget.onIncidentUpdated(incident);
                            if (!context.mounted) return;
                            Navigator.of(ctx).pop();
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                backgroundColor: AppColors.tertiaryDark,
                                content: Text(
                                  'Task #${incident.id} marked as Resolved! Reporter notified for confirmation.',
                                ),
                              ),
                            );
                          } catch (error) {
                            if (!mounted) return;
                            setState(() {
                              incident.status = previousStatus;
                              incident.verificationStatus =
                                  previousVerification;
                              incident.resolutionNotes = previousNotes;
                              incident.assignedTech = previousTech;
                              incident.assignedTechId = previousTechId;
                            });
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Could not mark resolved: $error'),
                              ),
                            );
                          }
                        }
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.tertiary,
                  ),
                  child: const Text(
                    'Confirm Resolved',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final unreadNotifs =
        widget.notifications.where((n) => !n.isRead).length;
    final totalCount = widget.incidents.length;
    final urgentCount = widget.incidents
        .where((i) =>
            i.urgency == UrgencyLevel.urgent &&
            i.status != IncidentStatus.resolved)
        .length;
    final inProgressCount = widget.incidents
        .where((i) => i.status == IncidentStatus.inProgress)
        .length;
    final completedTodayCount =
        widget.incidents.where((i) => i.isResolvedToday).length;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(
            left: 16,
            right: 16,
            top: 12,
            bottom: 90,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.14),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.asset(
                            'assets/app_icon.png',
                            width: 38,
                            height: 38,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'CampusCare',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                          Text(
                            'Technician Tasks',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  IconButton(
                    onPressed: _openNotificationsSheet,
                    tooltip: 'Technician Notifications',
                    icon: Badge(
                      isLabelVisible: unreadNotifs > 0,
                      label: Text('$unreadNotifs'),
                      child: const Icon(
                        Icons.notifications_outlined,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Technician Profile & Shift HUD Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.surfaceContainerHigh),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.02),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              Stack(
                                children: [
                                  Container(
                                    width: 48,
                                    height: 48,
                                    decoration: const BoxDecoration(
                                      color: AppColors.primaryContainer,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Center(
                                      child: Icon(
                                        Icons.person,
                                        color: Colors.white,
                                        size: 30,
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    bottom: 0,
                                    right: 0,
                                    child: Container(
                                      width: 14,
                                      height: 14,
                                      decoration: BoxDecoration(
                                        color: _isOnDuty
                                            ? AppColors.tertiary
                                            : AppColors.outline,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: Colors.white,
                                          width: 2,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      widget.user?.name ?? 'Technician Staff',
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.onSurface,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Text(
                                      'Technician Staff • ${widget.user?.department ?? 'CICT Facilities'}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.onSurfaceVariant,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        // Duty Toggle Pill
                        GestureDetector(
                          onTap: () {
                            setState(() {
                              _isOnDuty = !_isOnDuty;
                            });
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  _isOnDuty
                                      ? 'Technician status: On Duty & Available'
                                      : 'Technician status: On Break (Paused)',
                                ),
                              ),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: _isOnDuty
                                  ? AppColors.tertiaryFixed
                                  : AppColors.surfaceContainer,
                              borderRadius: BorderRadius.circular(9999),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 7,
                                  height: 7,
                                  decoration: BoxDecoration(
                                    color: _isOnDuty
                                        ? AppColors.tertiaryDark
                                        : AppColors.outline,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  _isOnDuty ? 'On Duty' : 'On Break',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: _isOnDuty
                                        ? AppColors.tertiaryDark
                                        : AppColors.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Metrics Bento Row (Real DB counts only)
                    Row(
                      children: [
                        _buildBentoItem(
                          '$totalCount',
                          'Assigned\nTasks',
                          AppColors.primary,
                        ),
                        const SizedBox(width: 8),
                        _buildBentoItem(
                          '$inProgressCount',
                          'In\nProgress',
                          AppColors.tertiary,
                        ),
                        const SizedBox(width: 8),
                        _buildBentoItem(
                          '$completedTodayCount',
                          'Completed\nToday',
                          AppColors.secondary,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Filter Pills
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildTabPill('all', 'All Tasks ($totalCount)'),
                    _buildTabPill('urgent', 'Urgent ($urgentCount)'),
                    _buildTabPill('progress', 'In Progress ($inProgressCount)'),
                    _buildTabPill(
                        'completed', 'Completed Today ($completedTodayCount)'),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Section Heading
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Text(
                        'Assigned Incidents',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.onSurface,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainerHigh,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'Active Feed',
                          style: TextStyle(
                            fontSize: 10,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Row(
                    children: [
                      Icon(
                        Icons.sync_rounded,
                        size: 14,
                        color: AppColors.primary,
                      ),
                      SizedBox(width: 3),
                      Text(
                        'Auto-Sync',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Task Cards / Empty State
              if (widget.incidents.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.surfaceContainerHigh),
                  ),
                  child: const Column(
                    children: [
                      Icon(
                        Icons.assignment_turned_in_outlined,
                        size: 38,
                        color: AppColors.outline,
                      ),
                      SizedBox(height: 10),
                      Text(
                        'No assigned tasks yet.',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.onSurface,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Facility reports submitted by campus users will appear here automatically.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                )
              else if (_filteredTasks.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.surfaceContainerHigh),
                  ),
                  child: const Column(
                    children: [
                      Icon(
                        Icons.filter_list_off_rounded,
                        size: 34,
                        color: AppColors.outline,
                      ),
                      SizedBox(height: 8),
                      Text(
                        'No tasks match this filter.',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.onSurface,
                        ),
                      ),
                    ],
                  ),
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _filteredTasks.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final task = _filteredTasks[index];
                    return _buildTaskCard(task);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBentoItem(String number, String label, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              number,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: color,
                height: 1,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 10,
                color: AppColors.onSurfaceVariant,
                height: 1.1,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabPill(String key, String title) {
    final isSelected = _activeTab == key;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: () => setState(() => _activeTab = key),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary : AppColors.surfaceContainer,
            borderRadius: BorderRadius.circular(9999),
          ),
          child: Text(
            title,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isSelected ? Colors.white : AppColors.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTaskCard(IncidentReport task) {
    Color stripeColor = AppColors.primary;
    Color statusBg = AppColors.surfaceContainerHigh;
    Color statusText = AppColors.onSurfaceVariant;

    if (task.verificationStatus == 'needsFollowUp') {
      stripeColor = AppColors.error;
      statusBg = AppColors.errorContainer;
      statusText = AppColors.error;
    } else if (task.status == IncidentStatus.resolved) {
      stripeColor = AppColors.tertiary;
      statusBg = AppColors.tertiaryContainer;
      statusText = AppColors.tertiaryDark;
    } else if (task.status == IncidentStatus.inProgress) {
      stripeColor = AppColors.primary;
      statusBg = AppColors.secondaryContainer;
      statusText = AppColors.onSecondaryContainer;
    } else if (task.urgency == UrgencyLevel.urgent) {
      stripeColor = AppColors.error;
      statusBg = AppColors.warningContainer;
      statusText = AppColors.onWarningContainer;
    } else {
      statusBg = AppColors.warningContainer;
      statusText = AppColors.onWarningContainer;
    }

    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => TicketDetailsScreen(incident: task),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.surfaceContainerHigh),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 5, color: stripeColor),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Badges & Reference Number
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: task.urgency == UrgencyLevel.urgent
                                        ? AppColors.errorContainer
                                        : AppColors.surfaceContainer,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (task.urgency == UrgencyLevel.urgent)
                                        const Padding(
                                          padding: EdgeInsets.only(right: 2),
                                          child: Icon(
                                            Icons.priority_high_rounded,
                                            size: 12,
                                            color: AppColors.error,
                                          ),
                                        ),
                                      Text(
                                        task.urgencyLabel,
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                          color:
                                              task.urgency == UrgencyLevel.urgent
                                                  ? AppColors.error
                                                  : AppColors.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: statusBg,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    task.statusLabel,
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: statusText,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '#${task.id}',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),

                      // Report Title
                      Text(
                        task.title,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          decoration: task.status == IncidentStatus.resolved
                              ? TextDecoration.lineThrough
                              : null,
                          color: AppColors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),

                      // Building & Room Location
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on_rounded,
                            size: 14,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              (task.fixture != null &&
                                      task.fixture!.trim().isNotEmpty)
                                  ? '${task.location} • ${task.fixture}'
                                  : task.location,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (task.description.trim().isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          task.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.onSurfaceVariant,
                            height: 1.35,
                          ),
                        ),
                      ],
                      if (task.imageUrl != null &&
                          task.imageUrl!.trim().isNotEmpty) ...[
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.network(
                            task.imageUrl!.trim(),
                            height: 110,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const SizedBox.shrink(),
                          ),
                        ),
                      ],
                      const SizedBox(height: 6),

                      // Reporter & Submission Date
                      Text(
                        'Reported by ${task.reportedBy} • ${task.formattedSubmissionDate}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.outline,
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Task Status Management Actions (no Call Faculty button)
                      Row(
                        children: [
                          if (task.status == IncidentStatus.pending) ...[
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: () => _startTask(task),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 8),
                                ),
                                icon: const Icon(
                                  Icons.play_arrow_rounded,
                                  size: 16,
                                ),
                                label: const Text(
                                  'Start Task',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => _openStatusBottomSheet(task),
                                style: OutlinedButton.styleFrom(
                                  side: const BorderSide(
                                    color: AppColors.surfaceContainerHigh,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 8),
                                ),
                                icon: const Icon(
                                  Icons.edit_note_rounded,
                                  size: 16,
                                  color: AppColors.primary,
                                ),
                                label: const Text(
                                  'Update Status',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.onSurface,
                                  ),
                                ),
                              ),
                            ),
                          ] else if (task.status ==
                              IncidentStatus.inProgress) ...[
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => _openStatusBottomSheet(task),
                                style: OutlinedButton.styleFrom(
                                  side: const BorderSide(
                                    color: AppColors.surfaceContainerHigh,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 8),
                                ),
                                icon: const Icon(
                                  Icons.edit_note_rounded,
                                  size: 16,
                                  color: AppColors.primary,
                                ),
                                label: const Text(
                                  'Update Status',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.onSurface,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: () => _openResolutionModal(task),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.tertiary,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 8),
                                ),
                                icon: const Icon(
                                  Icons.check_circle_rounded,
                                  size: 16,
                                ),
                                label: const Text(
                                  'Mark as Resolved',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ] else ...[
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => _openStatusBottomSheet(task),
                                style: OutlinedButton.styleFrom(
                                  side: const BorderSide(
                                    color: AppColors.surfaceContainerHigh,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 8),
                                ),
                                icon: const Icon(
                                  Icons.edit_note_rounded,
                                  size: 16,
                                  color: AppColors.primary,
                                ),
                                label: const Text(
                                  'Update Status',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.onSurface,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          TicketDetailsScreen(incident: task),
                                    ),
                                  );
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.surfaceContainer,
                                  foregroundColor: AppColors.onSurface,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 8),
                                ),
                                icon: const Icon(
                                  Icons.receipt_long_rounded,
                                  size: 16,
                                ),
                                label: const Text(
                                  'View Log',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
