import 'dart:ui';
import 'package:flutter/material.dart';
import '../models/incident.dart';
import '../models/user.dart';
import '../services/firestore_service.dart';
import '../theme/app_colors.dart';
import 'dashboard_screen.dart';
import 'submit_report_screen.dart';
import 'technician_tasks_screen.dart';
import 'profile_screen.dart';

class MainShell extends StatefulWidget {
  final AppUser? user;
  final VoidCallback onSignOut;

  const MainShell({super.key, this.user, required this.onSignOut});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;
  late final Stream<List<IncidentReport>>? _incidentsStream;

  @override
  void initState() {
    super.initState();
    final user = widget.user;
    if (user == null) {
      _incidentsStream = null;
    } else if (user.role == UserRole.technician) {
      _incidentsStream = FirestoreService().streamTechnicianTasks(user.id);
    } else {
      _incidentsStream = FirestoreService().streamUserIncidents(user.id);
    }
  }

  Future<void> _onIncidentUpdated(IncidentReport updated) async {
    await FirestoreService().updateIncident(updated, widget.user!.id);
  }

  @override
  Widget build(BuildContext context) {
    final isTechnician = widget.user?.role == UserRole.technician;
    final tabs = isTechnician
        ? const [
            (icon: Icons.assignment_turned_in_rounded, label: 'Tasks'),
            (icon: Icons.person_rounded, label: 'Profile'),
          ]
        : const [
            (icon: Icons.home_rounded, label: 'Dashboard'),
            (icon: Icons.add_circle_outline_rounded, label: 'Report'),
            (icon: Icons.person_rounded, label: 'Profile'),
          ];

    return StreamBuilder<List<IncidentReport>>(
      stream: _incidentsStream,
      builder: (context, snapshot) {
        final incidents = snapshot.data ?? const <IncidentReport>[];
        final profileIndex = tabs.length - 1;
        final pages = isTechnician
            ? <Widget>[
                TechnicianTasksScreen(
                  incidents: incidents,
                  onIncidentUpdated: _onIncidentUpdated,
                ),
                ProfileScreen(user: widget.user, onSignOut: widget.onSignOut),
              ]
            : <Widget>[
                DashboardScreen(
                  user: widget.user,
                  incidents: incidents,
                  onNavigateToReport: () => setState(() => _currentIndex = 1),
                  onOpenProfile: () => setState(() => _currentIndex = profileIndex),
                ),
                SubmitReportScreen(
                  user: widget.user!,
                  onReturnToDashboard: () => setState(() => _currentIndex = 0),
                ),
                ProfileScreen(user: widget.user, onSignOut: widget.onSignOut),
              ];

        return Scaffold(
          extendBody: true,
          body: snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData
              ? const Center(child: CircularProgressIndicator())
              : IndexedStack(index: _currentIndex, children: pages),
          bottomNavigationBar: SafeArea(
            child: Container(
              margin: const EdgeInsets.only(left: 16, right: 16, bottom: 12),
              height: 64,
              decoration: BoxDecoration(
                color: AppColors.darkGlass,
                borderRadius: BorderRadius.circular(9999),
                border: Border.all(color: Colors.white.withValues(alpha: 0.12), width: 1),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF0B1C30).withValues(alpha: 0.28),
                    blurRadius: 28,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(9999),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      for (var index = 0; index < tabs.length; index++)
                        _buildNavDockItem(
                          index: index,
                          icon: tabs[index].icon,
                          label: tabs[index].label,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildNavDockItem({
    required int index,
    required IconData icon,
    required String label,
  }) {
    final isSelected = _currentIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _currentIndex = index),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary.withValues(alpha: 0.2) : Colors.transparent,
          borderRadius: BorderRadius.circular(9999),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 22,
              color: isSelected ? AppColors.primary : Colors.white60,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? AppColors.primary : Colors.white60,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

