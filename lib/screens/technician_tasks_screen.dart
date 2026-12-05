import 'package:flutter/material.dart';
import '../models/incident.dart';
import '../theme/app_colors.dart';
import 'ticket_details_screen.dart';

class TechnicianTasksScreen extends StatefulWidget {
  final List<IncidentReport> incidents;
  final Future<void> Function(IncidentReport) onIncidentUpdated;

  const TechnicianTasksScreen({
    super.key,
    required this.incidents,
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
        return widget.incidents.where((i) => i.urgency == UrgencyLevel.urgent).toList();
      case 'progress':
        return widget.incidents.where((i) => i.status == IncidentStatus.inProgress).toList();
      case 'completed':
        return widget.incidents.where((i) => i.status == IncidentStatus.resolved).toList();
      default:
        return widget.incidents;
    }
  }

  void _openStatusBottomSheet(IncidentReport incident) {
    IncidentStatus selectedStatus = incident.status;
    final remarksController = TextEditingController();
    final List<String> currentParts = List.from(incident.partsUsed);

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
                          icon: const Icon(Icons.close_rounded, size: 20, color: AppColors.onSurfaceVariant),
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
                          _buildStageButton('Pending', selectedStatus == IncidentStatus.pending, () {
                            setSheetState(() => selectedStatus = IncidentStatus.pending);
                          }),
                          _buildStageButton('In Progress', selectedStatus == IncidentStatus.inProgress, () {
                            setSheetState(() => selectedStatus = IncidentStatus.inProgress);
                          }),
                          _buildStageButton('Resolved', selectedStatus == IncidentStatus.resolved, () {
                            setSheetState(() => selectedStatus = IncidentStatus.resolved);
                          }),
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
                        hintText: 'Detailed fault isolation notes, diagnostics...',
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Parts Requisitioned
                    const Text(
                      'PARTS & SUPPLIES REQUISITIONED',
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
                        ...currentParts.map((part) => Chip(
                              backgroundColor: AppColors.surfaceContainer,
                              label: Text(part, style: const TextStyle(fontSize: 12)),
                              avatar: const Icon(Icons.check, size: 14, color: AppColors.tertiary),
                              deleteIcon: const Icon(Icons.close, size: 14),
                              onDeleted: () {
                                setSheetState(() {
                                  currentParts.remove(part);
                                });
                              },
                            )),
                        ActionChip(
                          backgroundColor: AppColors.primaryFixed,
                          avatar: const Icon(Icons.add, size: 16, color: AppColors.onPrimaryFixed),
                          label: const Text(
                            'Add Replaced Part',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.onPrimaryFixed),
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
                          final previousParts = List<String>.from(incident.partsUsed);
                          setState(() {
                            incident.status = selectedStatus;
                            incident.partsUsed.clear();
                            incident.partsUsed.addAll(currentParts);
                          });
                          try {
                            await widget.onIncidentUpdated(incident);
                            if (!context.mounted) return;
                            Navigator.of(ctx).pop();
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Status updated for #${incident.id}')),
                            );
                          } catch (error) {
                            incident.status = previousStatus;
                            incident.partsUsed
                              ..clear()
                              ..addAll(previousParts);
                            if (!context.mounted) return;
                            setState(() {});
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Could not update task: $error')),
                            );
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.tertiaryDark,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: const Text('Save Update & Sync Audit', style: TextStyle(fontWeight: FontWeight.w700)),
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
            color: isSelected ? AppColors.surfaceContainerLowest : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    )
                  ]
                : null,
          ),
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: isSelected ? AppColors.primary : AppColors.onSurfaceVariant,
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
        title: const Text('Add Material/Part', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: 'Enter part description'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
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

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: AppColors.surfaceContainerLowest,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: Row(
                children: [
                  const Icon(Icons.task_alt_rounded, color: AppColors.tertiary, size: 26),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Mark as Resolved',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                        Text(
                          '#${incident.id}',
                          style: const TextStyle(fontSize: 11, color: AppColors.tertiary, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    incident.title,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.onSurface),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Please verify that work is completed, site is cleared, and equipment operates normally.',
                    style: TextStyle(fontSize: 11, color: AppColors.onSurfaceVariant),
                  ),
                  const SizedBox(height: 14),
                  CheckboxListTile(
                    value: check1,
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    activeColor: AppColors.tertiary,
                    title: const Text('Leak stopped & lines cleared', style: TextStyle(fontSize: 12)),
                    onChanged: (v) => setDialogState(() => check1 = v ?? false),
                  ),
                  CheckboxListTile(
                    value: check2,
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    activeColor: AppColors.tertiary,
                    title: const Text('Operating parameters verified', style: TextStyle(fontSize: 12)),
                    onChanged: (v) => setDialogState(() => check2 = v ?? false),
                  ),
                  CheckboxListTile(
                    value: check3,
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    activeColor: AppColors.tertiary,
                    title: const Text('Work area cleaned and safe', style: TextStyle(fontSize: 12)),
                    onChanged: (v) => setDialogState(() => check3 = v ?? false),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: (check1 && check2 && check3)
                      ? () {
                          setState(() {
                            incident.status = IncidentStatus.resolved;
                          });
                          widget.onIncidentUpdated(incident);
                          Navigator.of(ctx).pop();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              backgroundColor: AppColors.tertiaryDark,
                              content: Text('Task #${incident.id} marked as Resolved! Sent for department sign-off.'),
                            ),
                          );
                        }
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.tertiary,
                  ),
                  child: const Text('Tapos Na / Confirm', style: TextStyle(fontWeight: FontWeight.w700)),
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
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(left: 16, right: 16, top: 12, bottom: 90),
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
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.assignment_turned_in_rounded, color: Colors.white, size: 22),
                      ),
                      const SizedBox(width: 10),
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'CampusCare CICT',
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
                    onPressed: () {},
                    icon: const Icon(Icons.notifications_outlined, color: AppColors.onSurfaceVariant),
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
                        Row(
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
                                    child: Icon(Icons.person, color: Colors.white, size: 30),
                                  ),
                                ),
                                Positioned(
                                  bottom: 0,
                                  right: 0,
                                  child: Container(
                                    width: 14,
                                    height: 14,
                                    decoration: BoxDecoration(
                                      color: _isOnDuty ? AppColors.tertiary : AppColors.outline,
                                      shape: BoxShape.circle,
                                      border: Border.all(color: Colors.white, width: 2),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(width: 12),
                            const Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Engr. Arnel Santos',
                                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.onSurface),
                                ),
                                Text(
                                  'Lead Technician • CICT Facilities',
                                  style: TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant),
                                ),
                              ],
                            ),
                          ],
                        ),
                        // Duty Toggle Pill
                        GestureDetector(
                          onTap: () {
                            setState(() {
                              _isOnDuty = !_isOnDuty;
                            });
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(_isOnDuty
                                    ? 'Technician status: On Duty & Available'
                                    : 'Technician status: On Break (Paused)'),
                              ),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: _isOnDuty ? AppColors.tertiaryFixed : AppColors.surfaceContainer,
                              borderRadius: BorderRadius.circular(9999),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 7,
                                  height: 7,
                                  decoration: BoxDecoration(
                                    color: _isOnDuty ? AppColors.tertiaryDark : AppColors.outline,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  _isOnDuty ? 'On Duty' : 'On Break',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: _isOnDuty ? AppColors.tertiaryDark : AppColors.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Metrics Bento Row
                    Row(
                      children: [
                        _buildBentoItem('5', 'Assigned\nToday', AppColors.primary),
                        const SizedBox(width: 8),
                        _buildBentoItem('2', 'In\nProgress', AppColors.tertiary),
                        const SizedBox(width: 8),
                        _buildBentoItem('3', 'Verify\nPending', AppColors.secondary),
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
                    _buildTabPill('all', 'All Tasks (5)'),
                    _buildTabPill('urgent', 'Urgent (2)'),
                    _buildTabPill('progress', 'In Progress (2)'),
                    _buildTabPill('completed', 'Completed Today (3)'),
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
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.onSurface),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainerHigh,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text('Active Feed', style: TextStyle(fontSize: 10, color: AppColors.onSurfaceVariant)),
                      ),
                    ],
                  ),
                  const Row(
                    children: [
                      Icon(Icons.sync_rounded, size: 14, color: AppColors.primary),
                      SizedBox(width: 3),
                      Text('Auto-Sync', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.primary)),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Task Cards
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
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: color, height: 1),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 10, color: AppColors.onSurfaceVariant, height: 1.1),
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
    if (task.status == IncidentStatus.resolved) {
      stripeColor = AppColors.tertiary;
    } else if (task.urgency == UrgencyLevel.urgent) {
      stripeColor = AppColors.error;
    }

    return Container(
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
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(width: 5, height: 170, color: stripeColor),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Badges
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Wrap(
                        spacing: 6,
                        children: [
                          if (task.urgency == UrgencyLevel.urgent)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.errorContainer,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.priority_high_rounded, size: 12, color: AppColors.error),
                                  SizedBox(width: 2),
                                  Text('Urgent', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.error)),
                                ],
                              ),
                            ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: task.status == IncidentStatus.resolved
                                  ? AppColors.tertiaryContainer
                                  : AppColors.secondaryContainer,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              task.status == IncidentStatus.resolved ? 'Completed' : 'In Progress',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: task.status == IncidentStatus.resolved
                                    ? AppColors.tertiaryDark
                                    : AppColors.onSecondaryContainer,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Text(
                        '#${task.id}',
                        style: const TextStyle(fontSize: 11, color: AppColors.onSurfaceVariant),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  Text(
                    task.title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      decoration: task.status == IncidentStatus.resolved ? TextDecoration.lineThrough : null,
                      color: AppColors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),

                  Row(
                    children: [
                      const Icon(Icons.location_on_rounded, size: 14, color: AppColors.primary),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          task.location,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11, color: AppColors.onSurfaceVariant),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),

                  Text(
                    'Reported by ${task.reportedBy} • ${task.timeAgo}',
                    style: const TextStyle(fontSize: 11, color: AppColors.outline),
                  ),
                  const SizedBox(height: 12),

                  // Actions
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _openStatusBottomSheet(task),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: AppColors.surfaceContainerHigh),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            padding: const EdgeInsets.symmetric(vertical: 8),
                          ),
                          icon: const Icon(Icons.edit_note_rounded, size: 16, color: AppColors.primary),
                          label: const Text('Update Status', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.onSurface)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: task.status == IncidentStatus.resolved
                              ? () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (context) => TicketDetailsScreen(incident: task),
                                    ),
                                  );
                                }
                              : () => _openResolutionModal(task),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: task.status == IncidentStatus.resolved
                                ? AppColors.surfaceContainer
                                : AppColors.tertiary,
                            foregroundColor: task.status == IncidentStatus.resolved
                                ? AppColors.onSurface
                                : Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            padding: const EdgeInsets.symmetric(vertical: 8),
                          ),
                          icon: Icon(
                            task.status == IncidentStatus.resolved
                                ? Icons.receipt_long_rounded
                                : Icons.check_circle_rounded,
                            size: 16,
                          ),
                          label: Text(
                            task.status == IncidentStatus.resolved ? 'View Log' : 'Resolved',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
