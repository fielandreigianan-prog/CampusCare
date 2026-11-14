import 'dart:ui';
import 'package:flutter/material.dart';
import '../models/incident.dart';
import '../theme/app_colors.dart';
import 'dashboard_screen.dart';
import 'submit_report_screen.dart';
import 'technician_tasks_screen.dart';
import 'profile_screen.dart';

class MainShell extends StatefulWidget {
  final VoidCallback onSignOut;

  const MainShell({super.key, required this.onSignOut});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;
  late List<IncidentReport> _incidents;

  @override
  void initState() {
    super.initState();
    _incidents = IncidentReport.sampleData();
  }

  void _onReportCreated(IncidentReport newReport) {
    setState(() {
      _incidents.insert(0, newReport);
    });
  }

  void _onIncidentUpdated(IncidentReport updated) {
    setState(() {
      final index = _incidents.indexWhere((i) => i.id == updated.id);
      if (index != -1) {
        _incidents[index] = updated;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = [
      DashboardScreen(
        incidents: _incidents,
        onNavigateToReport: () => setState(() => _currentIndex = 1),
        onOpenProfile: () => setState(() => _currentIndex = 3),
      ),
      SubmitReportScreen(
        onReportCreated: _onReportCreated,
        onReturnToDashboard: () => setState(() => _currentIndex = 0),
      ),
      TechnicianTasksScreen(
        incidents: _incidents,
        onIncidentUpdated: _onIncidentUpdated,
      ),
      ProfileScreen(
        onSignOut: widget.onSignOut,
      ),
    ];

    return Scaffold(
      extendBody: true,
      body: IndexedStack(
        index: _currentIndex,
        children: pages,
      ),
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
                  _buildNavDockItem(
                    index: 0,
                    icon: Icons.home_rounded,
                    label: 'Dashboard',
                  ),
                  _buildNavDockItem(
                    index: 1,
                    icon: Icons.add_circle_outline_rounded,
                    label: 'Report',
                  ),
                  _buildNavDockItem(
                    index: 2,
                    icon: Icons.assignment_turned_in_rounded,
                    label: 'Tasks',
                  ),
                  _buildNavDockItem(
                    index: 3,
                    icon: Icons.person_rounded,
                    label: 'Profile',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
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

