import 'package:flutter/material.dart';
import '../models/app_notification.dart';
import '../models/email_message.dart';
import '../models/incident.dart';
import '../models/user.dart';
import '../services/email_service.dart';
import '../services/firestore_service.dart';
import '../theme/app_colors.dart';
import 'ticket_details_screen.dart';

class DashboardScreen extends StatefulWidget {
  final AppUser? user;
  final List<IncidentReport> incidents;
  final List<AppNotification> notifications;
  final VoidCallback onNavigateToReport;
  final VoidCallback onOpenProfile;

  const DashboardScreen({
    super.key,
    this.user,
    required this.incidents,
    this.notifications = const [],
    required this.onNavigateToReport,
    required this.onOpenProfile,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  String _activeFilter = 'all'; // all, my, labs, classrooms, offices
  List<EmailMessage> _emails = [];
  bool _isLoadingEmails = false;
  String? _emailError;
  bool _showOnlyUnreadEmails = false;
  late final VoidCallback _emailListener;

  @override
  void initState() {
    super.initState();
    _emailListener = () {
      if (mounted) {
        setState(() {
          _emails = EmailService().emailsNotifier.value;
        });
      }
    };
    EmailService().emailsNotifier.addListener(_emailListener);
    _loadEmails();
  }

  @override
  void dispose() {
    EmailService().emailsNotifier.removeListener(_emailListener);
    super.dispose();
  }

  Future<void> _loadEmails({bool forceRefresh = false}) async {
    setState(() {
      _isLoadingEmails = true;
      _emailError = null;
    });

    try {
      final list = await EmailService().fetchEmails(forceRefresh: forceRefresh);
      if (mounted) {
        setState(() {
          _emails = list;
          _isLoadingEmails = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _emailError = e.toString().replaceAll('Exception: ', '');
          _isLoadingEmails = false;
        });
      }
    }
  }

  Future<void> _handleRefreshAll() async {
    await Future.wait([
      _loadEmails(forceRefresh: true),
      Future.delayed(const Duration(milliseconds: 500)),
    ]);
  }

  List<IncidentReport> get _filteredIncidents {
    switch (_activeFilter) {
      case 'my':
        return widget.incidents.where((i) => i.isMyReport).toList();
      case 'labs':
        return widget.incidents
            .where((i) => i.location.toLowerCase().contains('lab') || i.category.contains('AV') || i.category.contains('Lighting'))
            .toList();
      case 'offices':
        return widget.incidents
            .where((i) => i.location.toLowerCase().contains('office') || i.location.toLowerCase().contains('server'))
            .toList();
      case 'classrooms':
        return widget.incidents
            .where((i) => i.location.toLowerCase().contains('rm') && !i.location.toLowerCase().contains('office'))
            .toList();
      default:
        return widget.incidents;
    }
  }

  void _openTicketDetails(IncidentReport incident) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => TicketDetailsScreen(incident: incident),
      ),
    );
  }

  int get _unreadEmailCount => _emails.where((e) => !e.isRead).length;

  int get _unreadNotificationCount =>
      widget.notifications.where((n) => !n.isRead).length + _unreadEmailCount;

  Future<void> _handleResolutionResponse(
    AppNotification notification, {
    required bool isConfirmed,
  }) async {
    final reporter = widget.user;
    if (reporter == null) return;

    String? feedback;
    if (!isConfirmed) {
      final controller = TextEditingController();
      final submitted = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppColors.surfaceContainerLowest,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            'Still Not Fixed • #${notification.incidentId}',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Let the technician know what still needs attention:',
                style: TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: controller,
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText: 'Optional follow-up note...',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
              child: const Text('Send Follow-Up'),
            ),
          ],
        ),
      );
      if (submitted != true) return;
      feedback = controller.text.trim();
    }

    try {
      await FirestoreService().respondToResolution(
        notification: notification,
        reporter: reporter,
        isConfirmed: isConfirmed,
        feedback: feedback,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor:
              isConfirmed ? AppColors.tertiaryDark : AppColors.warning,
          content: Text(
            isConfirmed
                ? 'Report #${notification.incidentId} verified as Resolved.'
                : 'Follow-up requested for #${notification.incidentId}. Technician notified.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update response: $error')),
      );
    }
  }

  List<EmailMessage> get _filteredEmails {
    if (_showOnlyUnreadEmails) {
      return _emails.where((e) => !e.isRead).toList();
    }
    return _emails;
  }

  String _formatEmailDate(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays == 1) return 'Yesterday';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${dt.month}/${dt.day}/${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    final activeCount = widget.incidents.where((i) => i.status != IncidentStatus.resolved).length;
    final inProgressCount = widget.incidents.where((i) => i.status == IncidentStatus.inProgress).length;
    final resolvedCount = widget.incidents.where((i) => i.status == IncidentStatus.resolved).length;
    final unreadEmails = _unreadNotificationCount;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _handleRefreshAll,
          color: AppColors.primary,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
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
                              'Dashboard',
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
                    Row(
                      children: [
                        IconButton(
                          onPressed: _showEmailInboxSheet,
                          tooltip: 'Campus Mailbox ($unreadEmails unread)',
                          icon: Badge(
                            isLabelVisible: unreadEmails > 0,
                            label: Text('$unreadEmails'),
                            child: const Icon(Icons.notifications_outlined, color: AppColors.onSurfaceVariant),
                          ),
                        ),
                        GestureDetector(
                          onTap: widget.onOpenProfile,
                          child: Stack(
                            children: [
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: AppColors.primaryFixed,
                                  border: Border.all(color: AppColors.primary.withValues(alpha: 0.3), width: 1.5),
                                ),
                                child: Center(
                                  child: Text(
                                    widget.user?.name.split(' ').map((e) => e.isNotEmpty ? e[0] : '').take(2).join() ?? 'MJ',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                              ),
                              Positioned(
                                bottom: 0,
                                right: 0,
                                child: Container(
                                  width: 10,
                                  height: 10,
                                  decoration: BoxDecoration(
                                    color: AppColors.tertiary,
                                    shape: BoxShape.circle,
                                    border: Border.all(color: Colors.white, width: 2),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Greeting & Tags
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppColors.secondaryContainer,
                                  borderRadius: BorderRadius.circular(9999),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 6,
                                      height: 6,
                                      decoration: const BoxDecoration(
                                        color: AppColors.primary,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      widget.user?.role == UserRole.technician
                                          ? 'Technician • CICT Physical Plant'
                                          : widget.user?.role == UserRole.admin
                                              ? 'Administrator • Dean Office'
                                              : widget.user?.role.name ?? '',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.onSecondaryContainer,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceContainerHigh,
                                  borderRadius: BorderRadius.circular(9999),
                                ),
                                child: const Text(
                                  'CatSU Main',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Good morning, ${widget.user?.name ?? ''}',
                            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.onSurface,
                                ),
                          ),
                          Text(
                            widget.user?.department ?? 'College of Information and Communications Technology (CICT)',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    GestureDetector(
                      onTap: _showEmailInboxSheet,
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainerLowest,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.04),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            const Icon(Icons.notifications_active_outlined, color: AppColors.primary, size: 22),
                            if (unreadEmails > 0)
                              Positioned(
                                top: 8,
                                right: 8,
                                child: Container(
                                  width: 14,
                                  height: 14,
                                  decoration: const BoxDecoration(
                                    color: AppColors.error,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Center(
                                    child: Text(
                                      '$unreadEmails',
                                      style: const TextStyle(
                                        fontSize: 9,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

              // Report Notifications Section (Targeted to original reporter only)
              if (widget.notifications.isNotEmpty) ...[
                _buildReportNotificationsSection(),
                const SizedBox(height: 14),
              ],

              // Health Stats Row (3 Cards)
              Row(
                children: [
                  Expanded(
                    child: _buildStatCard(
                      icon: Icons.build_circle_outlined,
                      iconBg: AppColors.surfaceContainer,
                      iconColor: AppColors.primary,
                      tag: 'Total',
                      tagColor: AppColors.primary,
                      count: '$activeCount',
                      label: 'Active',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildStatCard(
                      icon: Icons.autorenew_rounded,
                      iconBg: AppColors.secondaryContainer,
                      iconColor: AppColors.secondary,
                      tag: '•',
                      tagColor: AppColors.secondary,
                      count: '$inProgressCount',
                      label: 'In Progress',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildStatCard(
                      icon: Icons.verified_rounded,
                      iconBg: AppColors.tertiaryContainer,
                      iconColor: AppColors.tertiary,
                      tag: '+8d',
                      tagColor: AppColors.tertiary,
                      count: '$resolvedCount',
                      label: 'Resolved',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Action Buttons Row
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: GestureDetector(
                      onTap: widget.onNavigateToReport,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AppColors.primary, AppColors.primaryContainer],
                          ),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.3),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(Icons.add_a_photo_rounded, color: Colors.white, size: 20),
                            ),
                            const SizedBox(width: 10),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Report an Issue',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                  Text(
                                    'Snap photo • Room tag',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Colors.white70,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 18),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          _activeFilter = 'my';
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                        decoration: BoxDecoration(
                          color: _activeFilter == 'my' ? AppColors.secondaryContainer : AppColors.surfaceContainerLowest,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.surfaceContainerHigh),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.bookmark_rounded, color: AppColors.primary, size: 18),
                            const SizedBox(width: 4),
                            const Text(
                              'Track Mine',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.onSurface,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.primaryFixed,
                                borderRadius: BorderRadius.circular(9999),
                              ),
                              child: Text(
                                '${widget.incidents.where((i) => i.isMyReport).length}',
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.onPrimaryFixed,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // CampusCare Mailbox & Communications (Inbox)
              _buildEmailInboxSection(),
              const SizedBox(height: 20),

              // Filter Pills Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Campus Incident Feed',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.onSurface,
                    ),
                  ),
                  Row(
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: AppColors.tertiary,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Text(
                        'Live sync',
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
              const SizedBox(height: 10),

              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildFilterPill('all', 'All (${widget.incidents.length})'),
                    _buildFilterPill('my', 'My Reports (${widget.incidents.where((i) => i.isMyReport).length})'),
                    _buildFilterPill('labs', 'Laboratories'),
                    _buildFilterPill('classrooms', 'Classrooms'),
                    _buildFilterPill('offices', 'Offices'),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Incident Cards List
              if (_filteredIncidents.isEmpty)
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
                      Icon(Icons.assignment_outlined, size: 34, color: AppColors.outline),
                      SizedBox(height: 8),
                      Text(
                        'No facility reports yet.',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.onSurface,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Submit a facility ticket to track maintenance updates in real time.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _filteredIncidents.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final incident = _filteredIncidents[index];
                    return _buildIncidentCard(incident);
                  },
                ),
              const SizedBox(height: 16),

              // Campus Dispatch Emergency Hotline Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainer,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(
                        color: AppColors.surfaceContainerLowest,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.support_agent_rounded, color: AppColors.primary, size: 22),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Emergency Campus Dispatch',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.onSurface,
                            ),
                          ),
                          Text(
                            'CatSU Facilities: Loc 114 / CICT Dean Office',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    ElevatedButton(
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Dialing Campus Emergency Hotline: Loc 114...')),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.surfaceContainerLowest,
                        foregroundColor: AppColors.primary,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text('Call', style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

  Widget _buildStatCard({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String tag,
    required Color tagColor,
    required String count,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.surfaceContainerHigh),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: iconColor, size: 16),
              ),
              Text(
                tag,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: tagColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            count,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AppColors.onSurface,
              height: 1,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterPill(String filterKey, String label) {
    final isSelected = _activeFilter == filterKey;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: () {
          setState(() {
            _activeFilter = filterKey;
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary : AppColors.surfaceContainer,
            borderRadius: BorderRadius.circular(9999),
          ),
          child: Text(
            label,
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

  Widget _buildIncidentCard(IncidentReport incident) {
    Color statusBg;
    Color statusText;
    final statusLabel = incident.statusLabel;

    if (incident.verificationStatus == 'needsFollowUp') {
      statusBg = AppColors.errorContainer;
      statusText = AppColors.error;
    } else {
      switch (incident.status) {
        case IncidentStatus.inProgress:
          statusBg = AppColors.secondaryContainer;
          statusText = AppColors.onSecondaryContainer;
          break;
        case IncidentStatus.resolved:
          statusBg = AppColors.tertiaryContainer;
          statusText = AppColors.tertiaryDark;
          break;
        case IncidentStatus.pending:
          statusBg = AppColors.warningContainer;
          statusText = AppColors.onWarningContainer;
          break;
      }
    }

    return GestureDetector(
      onTap: () => _openTicketDetails(incident),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.surfaceContainerHigh),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0F172A).withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Location & Status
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
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainerHigh,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.pin_drop_rounded, size: 12, color: AppColors.primary),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                incident.location,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainer,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          incident.category,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusBg,
                      borderRadius: BorderRadius.circular(9999),
                    ),
                    child: Text(
                      statusLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: statusText,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Title & Description
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (incident.isMyReport) ...[
                  Container(
                    margin: const EdgeInsets.only(top: 2, right: 6),
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text(
                      'YOU',
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
                Expanded(
                  child: Text(
                    incident.title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.onSurface,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              incident.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.onSurfaceVariant,
                height: 1.3,
              ),
            ),
            if (incident.imageUrl != null && incident.imageUrl!.trim().isNotEmpty) ...[
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.network(
                  incident.imageUrl!.trim(),
                  height: 120,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
            ],
            const SizedBox(height: 12),

            // Priority and time pill bar
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Container(
                        width: 22,
                        height: 22,
                        decoration: const BoxDecoration(
                          color: AppColors.surfaceContainer,
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            incident.reportedBy.isNotEmpty ? incident.reportedBy.substring(0, 1) : 'U',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          '${incident.reportedBy} • ${incident.formattedSubmissionDate}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Row(
                  children: [
                    if (incident.urgency == UrgencyLevel.urgent)
                      Container(
                        margin: const EdgeInsets.only(right: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.errorContainer,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'Urgent',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: AppColors.error,
                          ),
                        ),
                      ),
                    const Text(
                      'View details',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded, size: 16, color: AppColors.primary),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReportNotificationsSection() {
    final unreadCount = widget.notifications.where((n) => !n.isRead).length;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.surfaceContainerHigh),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.tertiaryContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.notifications_active_rounded,
                  color: AppColors.tertiaryDark,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text(
                          'Report Notifications',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.onSurface,
                          ),
                        ),
                        if (unreadCount > 0) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.tertiaryDark,
                              borderRadius: BorderRadius.circular(9999),
                            ),
                            child: Text(
                              '$unreadCount new',
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const Text(
                      'Updates for reports you submitted',
                      style: TextStyle(fontSize: 11, color: AppColors.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: widget.notifications.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) =>
                _buildNotificationCard(widget.notifications[index]),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationCard(AppNotification notif) {
    final awaiting = notif.needsReporterConfirmation;
    final confirmed = notif.actionStatus == 'confirmed';
    final reopened = notif.actionStatus == 'not_fixed';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: awaiting
            ? AppColors.tertiaryContainer.withValues(alpha: 0.3)
            : AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: awaiting
              ? AppColors.tertiary.withValues(alpha: 0.45)
              : AppColors.surfaceContainerHigh,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.primaryFixed,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '#${notif.incidentId}',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onPrimaryFixed,
                  ),
                ),
              ),
              Text(
                _formatEmailDate(notif.createdAt),
                style: const TextStyle(fontSize: 10, color: AppColors.outline),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            notif.incidentTitle,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.onSurface,
            ),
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
          if (awaiting) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () =>
                        _handleResolutionResponse(notif, isConfirmed: true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.tertiaryDark,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: const Icon(Icons.check_circle_rounded, size: 16),
                    label: const Text(
                      'Confirm Resolved',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () =>
                        _handleResolutionResponse(notif, isConfirmed: false),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.error,
                      side: BorderSide(color: AppColors.error.withValues(alpha: 0.5)),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: const Icon(Icons.report_problem_outlined, size: 16),
                    label: const Text(
                      'Still Not Fixed',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ] else if (confirmed) ...[
            const SizedBox(height: 8),
            const Text(
              'You confirmed this issue is resolved.',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.tertiaryDark,
              ),
            ),
          ] else if (reopened) ...[
            const SizedBox(height: 8),
            const Text(
              'Reported as still not fixed • Technician notified for follow-up.',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.error,
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ==========================================
  // CAMPUSCARE EMAIL & INBOX METHODS (ISSUES 2 & 3)
  // ==========================================

  Widget _buildEmailInboxSection() {
    final unread = _unreadEmailCount;
    final displayEmails = _filteredEmails;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.surfaceContainerHigh),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: AppColors.primaryFixed,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.mark_email_unread_rounded, color: AppColors.primary, size: 18),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Text(
                            'Campus Mailbox & Alerts',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.onSurface,
                            ),
                          ),
                          if (unread > 0) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                borderRadius: BorderRadius.circular(9999),
                              ),
                              child: Text(
                                '$unread new',
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const Text(
                        'CICT Dispatch, Facility Memos & Direct Emails',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Row(
                children: [
                  IconButton(
                    onPressed: _showReceiveNewEmailDialog,
                    tooltip: 'Simulate Incoming Email',
                    icon: const Icon(Icons.add_comment_rounded, color: AppColors.primary, size: 20),
                  ),
                  IconButton(
                    onPressed: () => _loadEmails(forceRefresh: true),
                    tooltip: 'Refresh Inbox',
                    icon: _isLoadingEmails
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                          )
                        : const Icon(Icons.refresh_rounded, color: AppColors.onSurfaceVariant, size: 20),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Filters row: All / Unread / Receive New Email Test Pill
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  GestureDetector(
                    onTap: () => setState(() => _showOnlyUnreadEmails = false),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: !_showOnlyUnreadEmails ? AppColors.secondaryContainer : AppColors.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(9999),
                      ),
                      child: Text(
                        'All (${_emails.length})',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: !_showOnlyUnreadEmails ? AppColors.onSecondaryContainer : AppColors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  GestureDetector(
                    onTap: () => setState(() => _showOnlyUnreadEmails = true),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: _showOnlyUnreadEmails ? AppColors.secondaryContainer : AppColors.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(9999),
                      ),
                      child: Text(
                        'Unread ($unread)',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: _showOnlyUnreadEmails ? AppColors.onSecondaryContainer : AppColors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              TextButton.icon(
                onPressed: _showReceiveNewEmailDialog,
                icon: const Icon(Icons.forward_to_inbox_rounded, size: 14),
                label: const Text('Test New Email', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Loading state
          if (_isLoadingEmails && _emails.isEmpty) ...[
            Container(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: const Center(
                child: Column(
                  children: [
                    SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2.5, color: AppColors.primary),
                    ),
                    SizedBox(height: 10),
                    Text(
                      'Fetching institutional mail & notices...',
                      style: TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ),
          ] else if (_emailError != null) ...[
            // Error State
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.errorContainer,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error_outline_rounded, color: AppColors.error, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _emailError!,
                      style: const TextStyle(fontSize: 12, color: AppColors.onErrorContainer),
                    ),
                  ),
                  TextButton(
                    onPressed: () => _loadEmails(forceRefresh: true),
                    child: const Text('Retry', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
          ] else if (displayEmails.isEmpty) ...[
            // Empty State
            Container(
              padding: const EdgeInsets.symmetric(vertical: 20),
              width: double.infinity,
              child: Column(
                children: [
                  const Icon(Icons.mark_email_read_outlined, size: 36, color: AppColors.outline),
                  const SizedBox(height: 8),
                  Text(
                    _showOnlyUnreadEmails
                        ? 'No unread emails in your inbox.'
                        : 'Your campus mailbox is empty.',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.onSurface),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Newly received facility and technician emails will appear here.',
                    style: TextStyle(fontSize: 11, color: AppColors.onSurfaceVariant),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ] else ...[
            // Emails list
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: displayEmails.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final email = displayEmails[index];
                return _buildEmailCard(email);
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEmailCard(EmailMessage email) {
    return Container(
      decoration: BoxDecoration(
        color: email.isRead
            ? AppColors.surfaceContainerLowest
            : AppColors.primaryFixed.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: email.isRead
              ? AppColors.surfaceContainerHigh
              : AppColors.primary.withValues(alpha: 0.35),
          width: email.isRead ? 1 : 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            EmailService().markAsRead(email.id);
            _showEmailDetailsDialog(email);
          },
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Row: Sender display name, tag, time
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: email.isRead ? AppColors.surfaceContainer : AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          email.senderName.isNotEmpty ? email.senderName[0].toUpperCase() : 'M',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: email.isRead ? AppColors.onSurfaceVariant : Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  email.senderName, // Display actual name (or fallback to email)
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: email.isRead ? FontWeight.w600 : FontWeight.w700,
                                    color: AppColors.onSurface,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (!email.isRead) ...[
                                const SizedBox(width: 6),
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: const BoxDecoration(
                                    color: AppColors.primary,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          Text(
                            email.senderEmail.isNotEmpty ? '<${email.senderEmail}>' : email.from,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.onSurfaceVariant,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceContainer,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            email.category,
                            style: const TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w600,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _formatEmailDate(email.receivedAt),
                          style: const TextStyle(
                            fontSize: 10,
                            color: AppColors.outline,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                // Subject
                Text(
                  email.subject,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: email.isRead ? FontWeight.w600 : FontWeight.w700,
                    color: AppColors.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                // Message Preview
                Text(
                  email.preview,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.onSurfaceVariant,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showEmailInboxSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.75,
          minChildSize: 0.4,
          maxChildSize: 0.95,
          expand: false,
          builder: (context, scrollController) {
            return Column(
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 12, bottom: 8),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'CampusCare Inbox',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                      ),
                      Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.done_all_rounded, size: 20),
                            tooltip: 'Mark All as Read',
                            onPressed: () async {
                              await EmailService().markAllAsRead();
                            },
                          ),
                          IconButton(
                            icon: const Icon(Icons.add_comment_rounded, size: 20),
                            tooltip: 'Simulate New Email',
                            onPressed: () {
                              Navigator.pop(context);
                              _showReceiveNewEmailDialog();
                            },
                          ),
                          IconButton(
                            icon: const Icon(Icons.close_rounded, size: 20),
                            onPressed: () => Navigator.pop(context),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: (_emails.isEmpty && widget.notifications.isEmpty)
                      ? const Center(
                          child: Text('No notifications or emails yet.'),
                        )
                      : ListView(
                          controller: scrollController,
                          padding: const EdgeInsets.all(16),
                          children: [
                            if (widget.notifications.isNotEmpty) ...[
                              const Text(
                                'Report Notifications',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.onSurface,
                                ),
                              ),
                              const SizedBox(height: 8),
                              for (final notif in widget.notifications) ...[
                                _buildNotificationCard(notif),
                                const SizedBox(height: 8),
                              ],
                              const SizedBox(height: 12),
                            ],
                            if (_emails.isNotEmpty) ...[
                              const Text(
                                'Campus Mailbox',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.onSurface,
                                ),
                              ),
                              const SizedBox(height: 8),
                              for (final email in _emails) ...[
                                _buildEmailCard(email),
                                const SizedBox(height: 8),
                              ],
                            ],
                          ],
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showEmailDetailsDialog(EmailMessage email) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerLowest,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        actionsPadding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.primaryFixed,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    email.category,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: AppColors.onPrimaryFixed,
                    ),
                  ),
                ),
                Text(
                  _formatEmailDate(email.receivedAt),
                  style: const TextStyle(fontSize: 11, color: AppColors.outline),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              email.subject,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, height: 1.25),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Sender info card
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text(
                          'From: ',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.onSurfaceVariant),
                        ),
                        Expanded(
                          child: Text(
                            email.senderName, // Actual display name
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.onSurface),
                          ),
                        ),
                      ],
                    ),
                    if (email.senderEmail.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          const Text(
                            'Email: ',
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.onSurfaceVariant),
                          ),
                          Expanded(
                            child: Text(
                              email.senderEmail,
                              style: const TextStyle(fontSize: 11, color: AppColors.primary),
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 2),
                    Text(
                      'Raw Header: ${email.from}',
                      style: const TextStyle(fontSize: 9, color: AppColors.outline),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              // Body
              Text(
                email.body,
                style: const TextStyle(fontSize: 13, height: 1.4, color: AppColors.onSurface),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              EmailService().deleteEmail(email.id);
              Navigator.pop(ctx);
            },
            child: const Text('Delete', style: TextStyle(color: AppColors.error)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showReceiveNewEmailDialog() {
    final fromController = TextEditingController(text: 'Engr. Carlos Mendoza <c.mendoza@catsu.edu.ph>');
    final subjectController = TextEditingController(text: 'Elevator #2 Sensor Recalibration Complete');
    final bodyController = TextEditingController(text: 'The facility engineering team has recalibrated and verified the optical door sensors in West Wing Elevator 2. Safe for campus operation.');

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDlgState) {
          return AlertDialog(
            backgroundColor: AppColors.surfaceContainerLowest,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: const Row(
              children: [
                Icon(Icons.mark_email_unread_rounded, color: AppColors.primary, size: 22),
                SizedBox(width: 8),
                Text('Test Incoming Email', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Pick a scenario or enter a custom From field to verify display name parsing & email fallback:',
                    style: TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      ActionChip(
                        label: const Text('With Display Name', style: TextStyle(fontSize: 10)),
                        avatar: const Icon(Icons.person, size: 12),
                        onPressed: () {
                          setDlgState(() {
                            fromController.text = 'Engr. Carlos Mendoza <c.mendoza@catsu.edu.ph>';
                            subjectController.text = 'Elevator #2 Sensor Recalibration Complete';
                            bodyController.text = 'The facility engineering team has recalibrated and verified the optical door sensors in West Wing Elevator 2.';
                          });
                        },
                      ),
                      ActionChip(
                        label: const Text('No Name (Fallback)', style: TextStyle(fontSize: 10)),
                        avatar: const Icon(Icons.alternate_email, size: 12),
                        onPressed: () {
                          setDlgState(() {
                            fromController.text = 'safety-office@catsu.edu.ph';
                            subjectController.text = 'Campus Storm Advisory: Code Yellow';
                            bodyController.text = 'High winds expected over North Quad. Facility crews are securing outdoor signage and canopies.';
                          });
                        },
                      ),
                      ActionChip(
                        label: const Text('Quoted Name', style: TextStyle(fontSize: 10)),
                        avatar: const Icon(Icons.format_quote, size: 12),
                        onPressed: () {
                          setDlgState(() {
                            fromController.text = '"Prof. Eleanor Ramos" <e.ramos@catsu.edu.ph>';
                            subjectController.text = 'CICT Conference Room Booking Confirmed';
                            bodyController.text = 'Room reservation for the CICT Capstone Exhibition on Friday has been approved by the Dean\'s office.';
                          });
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Text('From Field (RFC 5322)', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  TextField(
                    controller: fromController,
                    decoration: const InputDecoration(
                      hintText: 'e.g. "Name" <email> or user@domain.com',
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text('Subject', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  TextField(
                    controller: subjectController,
                    decoration: const InputDecoration(
                      hintText: 'Email Subject',
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text('Message Body', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  TextField(
                    controller: bodyController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      hintText: 'Write email content...',
                      isDense: true,
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              ElevatedButton.icon(
                onPressed: () async {
                  final from = fromController.text.trim();
                  final subj = subjectController.text.trim();
                  final body = bodyController.text.trim();

                  if (from.isEmpty || subj.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('From and Subject are required.')),
                    );
                    return;
                  }

                  final scaffoldMessenger = ScaffoldMessenger.of(context);
                  final navigator = Navigator.of(ctx);

                  final newEmail = await EmailService().receiveNewEmail(
                    from: from,
                    subject: subj,
                    body: body,
                  );

                  navigator.pop();
                  scaffoldMessenger.showSnackBar(
                    SnackBar(
                      content: Row(
                        children: [
                          const Icon(Icons.mark_email_unread_rounded, color: Colors.white, size: 20),
                          const SizedBox(width: 8),
                          Expanded(child: Text('New email received from: ${newEmail.senderName}')),
                        ],
                      ),
                      backgroundColor: AppColors.tertiary,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
                icon: const Icon(Icons.send_rounded, size: 16),
                label: const Text('Receive Mail'),
              ),
            ],
          );
        },
      ),
    );
  }
}
