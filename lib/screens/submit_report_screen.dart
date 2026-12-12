import 'package:flutter/material.dart';
import '../models/incident.dart';
import '../models/user.dart';
import '../services/firestore_service.dart';
import '../theme/app_colors.dart';

class SubmitReportScreen extends StatefulWidget {
  final AppUser user;
  final VoidCallback onReturnToDashboard;

  const SubmitReportScreen({
    super.key,
    required this.user,
    required this.onReturnToDashboard,
  });

  @override
  State<SubmitReportScreen> createState() => _SubmitReportScreenState();
}

class _SubmitReportScreenState extends State<SubmitReportScreen> {
  String _selectedCategory = 'Projector / AV';
  String _selectedFloor = '2nd Floor';
  UrgencyLevel _selectedUrgency = UrgencyLevel.urgent;
  bool _isAnonymous = false;
  bool _isSubmitting = false;

    final TextEditingController _roomController = TextEditingController();
    final TextEditingController _stationController = TextEditingController();
    final TextEditingController _descriptionController = TextEditingController();
    final TextEditingController _imageUrlController = TextEditingController();

  final List<Map<String, dynamic>> _categories = [
    {
      'name': 'Projector / AV',
      'subtitle': 'Display & Audio',
      'icon': Icons.videocam_rounded,
    },
    {
      'name': 'Air Conditioning',
      'subtitle': 'HVAC / Cooling',
      'icon': Icons.mode_fan_off_rounded,
    },
    {
      'name': 'Lighting / Electrical',
      'subtitle': 'Outlets & Tubes',
      'icon': Icons.lightbulb_rounded,
    },
    {
      'name': 'Network / PC',
      'subtitle': 'LAN, PCs & Hubs',
      'icon': Icons.lan_rounded,
    },
    {
      'name': 'Plumbing / Restroom',
      'subtitle': 'Taps & Drainage',
      'icon': Icons.water_drop_rounded,
    },
    {
      'name': 'Furniture / Lock',
      'subtitle': 'Desks & Door Knob',
      'icon': Icons.chair_rounded,
    },
  ];

  Future<void> _handleSubmit() async {
    if (_descriptionController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please provide an issue description.')),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    final now = DateTime.now();
    final room = _roomController.text.trim();
    final description = _descriptionController.text.trim();
    final imageUrl = _imageUrlController.text.trim();
    final newReport = IncidentReport(
      id: 'CICT-${now.microsecondsSinceEpoch}',
      title: '${_selectedCategory.split(' / ').first} Issue at ${room.isEmpty ? _selectedFloor : room}',
      description: description,
      location: 'CICT $_selectedFloor${room.isEmpty ? '' : ' • $room'}',
      floor: _selectedFloor,
      room: room,
      fixture: _stationController.text.trim(),
      category: _selectedCategory,
      status: IncidentStatus.pending,
      urgency: _selectedUrgency,
      reportedBy: _isAnonymous ? 'Anonymous' : widget.user.name,
      reporterId: widget.user.id,
      reporterRole: widget.user.role.name,
      isMyReport: true,
      isAnonymous: _isAnonymous,
      assignedTech: '',
      assignedTechId: '',
      imageUrl: imageUrl.isEmpty ? null : imageUrl,
      verificationStatus: 'none',
      timeAgo: 'Just now',
      createdTime: now.toIso8601String(),
      timeline: [
        TimelineStep(
          stepNumber: 1,
          title: 'Ticket Created',
          timestamp: now.toIso8601String(),
          description: description,
          actor: _isAnonymous ? 'Anonymous' : widget.user.name,
          isCompleted: true,
        ),
      ],
    );

    try {
      await FirestoreService().saveIncident(newReport);
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      _showSuccessDialog(newReport);
    } catch (error) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not submit report: $error')),
      );
    }
  }

  @override
  void dispose() {
    _roomController.dispose();
    _stationController.dispose();
    _descriptionController.dispose();
    _imageUrlController.dispose();
    super.dispose();
  }

  void _showSuccessDialog(IncidentReport report) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          backgroundColor: AppColors.surfaceContainerLowest,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: const BoxDecoration(
                    color: AppColors.tertiaryContainer,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.task_alt_rounded,
                    color: AppColors.tertiaryDark,
                    size: 36,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Ticket #${report.id} Dispatched!',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Technicians on shift have been alerted for ${report.room}. You can track progress right from your student dashboard.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      widget.onReturnToDashboard();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('Return to Dashboard', style: TextStyle(fontWeight: FontWeight.w600)),
                  ),
                ),
              ],
            ),
          ),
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
                            'Submit Report',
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
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.primaryFixed,
                      border: Border.all(color: AppColors.primary.withValues(alpha: 0.3), width: 1.5),
                    ),
                    child: const Center(
                      child: Text(
                        'MJ',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.primary),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Friendly Banner
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.secondaryContainer,
                  borderRadius: BorderRadius.circular(9999),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.domain_rounded, size: 14, color: AppColors.primary),
                    SizedBox(width: 4),
                    Text(
                      'CatSU CICT Building Facilities',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.onSecondaryContainer),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Submit Facility Report',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.onSurface,
                    ),
              ),
              const Text(
                'Report broken equipment, electrical faults, or room repairs directly to the maintenance engineers.',
                style: TextStyle(fontSize: 13, color: AppColors.onSurfaceVariant),
              ),
              const SizedBox(height: 20),

              // Section 1: Issue Category Selection Grid
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.category_outlined, size: 18, color: AppColors.primary),
                      SizedBox(width: 6),
                      Text(
                        'Select Issue Category',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.onSurface),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.primaryFixed,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text(
                      'Required',
                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.onPrimaryFixed),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 2.2,
                ),
                itemCount: _categories.length,
                itemBuilder: (context, index) {
                  final cat = _categories[index];
                  final isSelected = _selectedCategory == cat['name'];
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedCategory = cat['name'] as String;
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerLowest,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isSelected ? AppColors.primary : AppColors.surfaceContainerHigh,
                          width: isSelected ? 1.5 : 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: isSelected
                                ? AppColors.primary.withValues(alpha: 0.1)
                                : Colors.black.withValues(alpha: 0.02),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: isSelected ? AppColors.primary : AppColors.surfaceContainer,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              cat['icon'] as IconData,
                              color: isSelected ? Colors.white : AppColors.onSurfaceVariant,
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  cat['name'] as String,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: isSelected ? AppColors.primary : AppColors.onSurface,
                                  ),
                                ),
                                Text(
                                  cat['subtitle'] as String,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: AppColors.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (isSelected)
                            const Icon(Icons.check_circle_rounded, size: 16, color: AppColors.primary),
                        ],
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 18),

              // Section 2: Location Information
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.surfaceContainerHigh),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.location_on_rounded, size: 18, color: AppColors.primary),
                        SizedBox(width: 6),
                        Text(
                          'Location Information',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.onSurface),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Floor Selector
                    const Text('Floor Level', style: TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant)),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _selectedFloor,
                          isExpanded: true,
                          items: const [
                            DropdownMenuItem(value: '1st Floor', child: Text('1st Floor')),
                            DropdownMenuItem(value: '2nd Floor', child: Text('2nd Floor')),
                            DropdownMenuItem(value: '3rd Floor', child: Text('3rd Floor')),
                          ],
                          onChanged: (val) {
                            if (val != null) setState(() => _selectedFloor = val);
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Specific Room / Space
                    const Text('Specific Room / Space', style: TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _roomController,
                      decoration: const InputDecoration(
                        hintText: 'e.g. CICT Room 204 or Multimedia Lab',
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Station / Fixture
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: const [
                        Text('Specific Fixture / Station', style: TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant)),
                        Text('Optional', style: TextStyle(fontSize: 11, color: AppColors.outline)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _stationController,
                      decoration: const InputDecoration(
                        hintText: 'e.g., Row 2 / Workstation 04 / Wall Switch',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Section 3: Urgency / Severity
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.surfaceContainerHigh),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.priority_high_rounded, size: 18, color: AppColors.primary),
                        SizedBox(width: 6),
                        Text(
                          'Issue Urgency Level',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.onSurface),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _buildUrgencyChip(UrgencyLevel.low, 'Low', 'Minor flaw', Icons.info_outline),
                        const SizedBox(width: 8),
                        _buildUrgencyChip(UrgencyLevel.medium, 'Medium', 'Needs fix', Icons.warning_amber_rounded),
                        const SizedBox(width: 8),
                        _buildUrgencyChip(UrgencyLevel.urgent, 'Urgent', 'Affects class', Icons.bolt_rounded),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.errorContainer.withValues(alpha: 0.4),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.bolt_rounded, size: 16, color: AppColors.error),
                          SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Critical issues notify on-duty technicians via SMS alert immediately.',
                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.error),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Section 4: Detailed Description
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.surfaceContainerHigh),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.edit_note_rounded, size: 20, color: AppColors.primary),
                            SizedBox(width: 6),
                            Text(
                              'Detailed Description',
                              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.onSurface),
                            ),
                          ],
                        ),
                        Text(
                          '${_descriptionController.text.length} / 500 characters',
                          style: const TextStyle(fontSize: 11, color: AppColors.onSurfaceVariant),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _descriptionController,
                      maxLines: 4,
                      maxLength: 500,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        counterText: '',
                        hintText: 'Describe the issue clearly (e.g. Projector bulb shuts off after 10 mins)...',
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Row(
                      children: [
                        Icon(Icons.lightbulb_outline_rounded, size: 14, color: AppColors.outline),
                        SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Tip: Mention scheduled class hours so priority can be escalated.',
                            style: TextStyle(fontSize: 11, color: AppColors.onSurfaceVariant),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.image_outlined, size: 16, color: AppColors.primary),
                            SizedBox(width: 6),
                            Text(
                              'Photo Attachment URL',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.onSurface),
                            ),
                          ],
                        ),
                        Text('Optional', style: TextStyle(fontSize: 11, color: AppColors.outline)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _imageUrlController,
                      keyboardType: TextInputType.url,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        hintText: 'https://... (optional photo link of the issue)',
                      ),
                    ),
                    if (_imageUrlController.text.trim().isNotEmpty) ...[
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.network(
                          _imageUrlController.text.trim(),
                          height: 140,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceContainerLow,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Text(
                              'Image preview unavailable for this link.',
                              style: TextStyle(fontSize: 11, color: AppColors.onSurfaceVariant),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Section 5: Reporter Identity & Anonymous Toggle
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.surfaceContainerHigh),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Stack(
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: const BoxDecoration(
                                color: AppColors.primaryContainer,
                                shape: BoxShape.circle,
                              ),
                              child: Center(
                                child: Text(
                                  _isAnonymous ? '?' : widget.user.name.split(' ').map((part) => part.isNotEmpty ? part[0] : '').take(2).join(),
                                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white),
                                ),
                              ),
                            ),
                            if (!_isAnonymous)
                              Positioned(
                                bottom: 0,
                                right: 0,
                                child: Container(
                                  width: 12,
                                  height: 12,
                                  decoration: const BoxDecoration(
                                    color: AppColors.tertiary,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.check, size: 8, color: Colors.white),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  _isAnonymous ? 'Anonymous' : widget.user.name,
                                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.onSurface),
                                ),
                                const SizedBox(width: 6),
                                if (!_isAnonymous)
                                  const Text(
                                    'Verified',
                                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.tertiary),
                                  ),
                              ],
                            ),
                            Text(
                              _isAnonymous ? 'Identity Hidden' : widget.user.email,
                              style: const TextStyle(fontSize: 11, color: AppColors.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        const Text('Anonymous', style: TextStyle(fontSize: 11, color: AppColors.onSurfaceVariant)),
                        Switch(
                          value: _isAnonymous,
                          activeThumbColor: AppColors.primary,
                          onChanged: (val) {
                            setState(() => _isAnonymous = val);
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Submit Button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _handleSubmit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 3,
                  ),
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                        )
                      : const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.send_rounded, size: 20, color: Colors.white),
                            SizedBox(width: 8),
                            Text(
                              'Submit Facility Ticket',
                              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white),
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

  Widget _buildUrgencyChip(UrgencyLevel level, String title, String subtitle, IconData icon) {
    final isSelected = _selectedUrgency == level;

    Color bg;
    Color border;
    Color iconColor;

    if (isSelected) {
      if (level == UrgencyLevel.urgent) {
        bg = AppColors.errorContainer;
        border = AppColors.error;
        iconColor = AppColors.error;
      } else if (level == UrgencyLevel.medium) {
        bg = AppColors.secondaryContainer;
        border = AppColors.primary;
        iconColor = AppColors.primary;
      } else {
        bg = AppColors.surfaceContainerHigh;
        border = AppColors.secondary;
        iconColor = AppColors.secondary;
      }
    } else {
      bg = AppColors.surfaceContainerLow;
      border = Colors.transparent;
      iconColor = AppColors.onSurfaceVariant;
    }

    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedUrgency = level;
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: border, width: isSelected ? 1.5 : 0),
          ),
          child: Column(
            children: [
              Icon(icon, size: 18, color: iconColor),
              const SizedBox(height: 4),
              Text(
                title,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: isSelected ? AppColors.onSurface : AppColors.onSurfaceVariant,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 10, color: AppColors.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
