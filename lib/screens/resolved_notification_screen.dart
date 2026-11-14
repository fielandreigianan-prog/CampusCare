import 'package:flutter/material.dart';
import '../models/incident.dart';
import '../theme/app_colors.dart';

class ResolvedNotificationScreen extends StatefulWidget {
  final IncidentReport incident;

  const ResolvedNotificationScreen({super.key, required this.incident});

  @override
  State<ResolvedNotificationScreen> createState() => _ResolvedNotificationScreenState();
}

class _ResolvedNotificationScreenState extends State<ResolvedNotificationScreen> {
  int _starCount = 5;
  final Set<String> _selectedChips = {'⚡ Fast response', '✨ Clean workmanship'};
  bool _isClosed = false;

  final List<String> _feedbackOptions = [
    '⚡ Fast response',
    '✨ Clean workmanship',
    '🤝 Courteous & professional',
    '🛠️ Complete fix',
  ];

  String get _ratingLabel {
    switch (_starCount) {
      case 1:
        return 'Unsatisfactory (1/5)';
      case 2:
        return 'Needs Improvement (2/5)';
      case 3:
        return 'Satisfactory (3/5)';
      case 4:
        return 'Good & Responsive (4/5)';
      case 5:
      default:
        return 'Excellent and very responsive! (5/5)';
    }
  }

  void _handleConfirmClose() {
    setState(() => _isClosed = true);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        backgroundColor: AppColors.tertiaryDark,
        content: Text('Feedback submitted & Ticket closed! Thank you.'),
      ),
    );
    Future.delayed(const Duration(milliseconds: 900), () {
      if (mounted) Navigator.of(context).pop();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Resolution Feedback',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.onSurface),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.onSurface),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(left: 16, right: 16, top: 10, bottom: 40),
        child: Column(
          children: [
            // Mock System Push Notification
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.inverseSurface,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.15),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: const [
                      Row(
                        children: [
                          Icon(Icons.notifications_active_rounded, size: 14, color: AppColors.tertiaryFixed),
                          SizedBox(width: 6),
                          Text(
                            'CAMPUSCARE CICT • JUST NOW',
                            style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white70, letterSpacing: 0.5),
                          ),
                        ],
                      ),
                      Text('2m ago', style: TextStyle(fontSize: 10, color: Colors.white60)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: AppColors.tertiaryDark,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.build_circle_rounded, color: AppColors.tertiaryFixed, size: 20),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Ticket #${widget.incident.id} Resolved! 🎉',
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              "Your report regarding '${widget.incident.title}' has been successfully completed.",
                              style: const TextStyle(fontSize: 11, color: Colors.white70),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Celebratory Hero Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.surfaceContainerHigh),
              ),
              child: Column(
                children: [
                  Container(
                    width: 58,
                    height: 58,
                    decoration: const BoxDecoration(
                      color: AppColors.tertiaryContainer,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.verified_rounded, size: 34, color: AppColors.tertiaryDark),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.tertiaryContainer,
                      borderRadius: BorderRadius.circular(9999),
                    ),
                    child: const Text(
                      'Resolved',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.tertiaryDark),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Your Reported Issue Has Been Resolved!',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.onSurface),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'The maintenance issue at ${widget.incident.location} has been addressed.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant),
                  ),
                  const SizedBox(height: 16),

                  // Highlights Grid
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: const [
                        Expanded(
                          child: Column(
                            children: [
                              Text('Time Resolved', style: TextStyle(fontSize: 10, color: AppColors.onSurfaceVariant)),
                              SizedBox(height: 2),
                              Text('2:45 PM Today', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Column(
                            children: [
                              Text('Turnaround Time', style: TextStyle(fontSize: 10, color: AppColors.onSurfaceVariant)),
                              SizedBox(height: 2),
                              Text('1h 35m', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.tertiaryDark)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Technician Details & Checklist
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
                          Icon(Icons.assignment_turned_in_rounded, size: 18, color: AppColors.primary),
                          SizedBox(width: 6),
                          Text('Resolution Summary', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                        ],
                      ),
                      Text('#${widget.incident.id}', style: const TextStyle(fontSize: 11, color: AppColors.primary, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Tech avatar
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: const BoxDecoration(
                                color: AppColors.primaryContainer,
                                shape: BoxShape.circle,
                              ),
                              child: const Center(
                                child: Text('AT', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(widget.incident.assignedTech, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                                    const SizedBox(width: 4),
                                    const Icon(Icons.check_circle_rounded, size: 14, color: AppColors.tertiary),
                                  ],
                                ),
                                const Text('CICT Facilities & IT Operations', style: TextStyle(fontSize: 11, color: AppColors.onSurfaceVariant)),
                              ],
                            ),
                          ],
                        ),
                        IconButton(
                          icon: const Icon(Icons.call_rounded, size: 18, color: AppColors.primary),
                          onPressed: () {},
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Solution Bullet Points
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Row(
                          children: [
                            Icon(Icons.handyman_rounded, size: 16, color: AppColors.primary),
                            SizedBox(width: 6),
                            Text('Action Taken / Solution:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                          ],
                        ),
                        SizedBox(height: 8),
                        Text('• Replaced clogged drainage hose and cleared condenser line.', style: TextStyle(fontSize: 12, height: 1.3)),
                        SizedBox(height: 4),
                        Text('• Tested unit running at 18°C for 30 minutes with zero condensation leaks.', style: TextStyle(fontSize: 12, height: 1.3)),
                        SizedBox(height: 4),
                        Text('• Surrounding workspace and power-connected computer tables cleared and safe.', style: TextStyle(fontSize: 12, height: 1.3)),
                        SizedBox(height: 8),
                        Row(
                          children: [
                            Icon(Icons.verified_user_rounded, size: 14, color: AppColors.tertiary),
                            SizedBox(width: 4),
                            Text('Passed CICT Safety & Hazard Inspection Checklist ✓', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.tertiaryDark)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Feedback & Star Rating
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.surfaceContainerHigh),
              ),
              child: Column(
                children: [
                  const Text('QUICK FEEDBACK', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.primary, letterSpacing: 0.5)),
                  const SizedBox(height: 2),
                  const Text('How was the service?', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                  const Text('Rate the response of the CICT Maintenance Team', style: TextStyle(fontSize: 11, color: AppColors.onSurfaceVariant)),
                  const SizedBox(height: 10),

                  // Stars
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (index) {
                      final starValue = index + 1;
                      return IconButton(
                        icon: Icon(
                          starValue <= _starCount ? Icons.star_rounded : Icons.star_border_rounded,
                          color: Colors.amber,
                          size: 32,
                        ),
                        onPressed: () {
                          setState(() {
                            _starCount = starValue;
                          });
                        },
                      );
                    }),
                  ),
                  Text(_ratingLabel, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.onSurface)),
                  const SizedBox(height: 12),

                  // Feedback Chips
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: _feedbackOptions.map((chipText) {
                      final isSelected = _selectedChips.contains(chipText);
                      return FilterChip(
                        label: Text(chipText, style: const TextStyle(fontSize: 11)),
                        selected: isSelected,
                        selectedColor: AppColors.secondaryContainer,
                        backgroundColor: AppColors.surfaceContainerLow,
                        onSelected: (val) {
                          setState(() {
                            if (val) {
                              _selectedChips.add(chipText);
                            } else {
                              _selectedChips.remove(chipText);
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Action Buttons
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isClosed ? null : _handleConfirmClose,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _isClosed ? AppColors.tertiary : AppColors.primary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(_isClosed ? Icons.check_circle_rounded : Icons.task_alt_rounded, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      _isClosed ? 'Ticket Closed' : 'Confirm & Close Ticket',
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

