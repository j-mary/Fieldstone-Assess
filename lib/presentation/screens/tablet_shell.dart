import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../domain/models.dart';
import '../app_controller.dart';
import '../widgets/common.dart';
import 'assessments_screen.dart';
import 'dashboard_screen.dart';
import 'login_screen.dart';
import 'sync_screen.dart';

class TabletShell extends StatefulWidget {
  const TabletShell({required this.controller, super.key});

  final AppController controller;

  @override
  State<TabletShell> createState() => _TabletShellState();
}

class _TabletShellState extends State<TabletShell> {
  int _selected = 0;

  @override
  Widget build(BuildContext context) {
    final user = widget.controller.user!;
    final pages = [
      DashboardScreen(
        controller: widget.controller,
        onViewAssessments: () => setState(() => _selected = 1),
      ),
      AssessmentsScreen(controller: widget.controller),
      SyncScreen(controller: widget.controller),
    ];
    return Scaffold(
      body: SafeArea(
        child: Row(
          children: [
            Container(
              width: 238,
              color: AppTheme.ink,
              padding: const EdgeInsets.fromLTRB(18, 26, 18, 20),
              child: Column(
                children: [
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12),
                    child: BrandMark(light: true),
                  ),
                  const SizedBox(height: 44),
                  _RailItem(
                    icon: Icons.grid_view_rounded,
                    label: 'Overview',
                    selected: _selected == 0,
                    onTap: () => setState(() => _selected = 0),
                  ),
                  _RailItem(
                    icon: user.role == UserRole.student
                        ? Icons.assignment_outlined
                        : Icons.fact_check_outlined,
                    label: user.role == UserRole.student
                        ? 'My exams'
                        : 'Assessments',
                    selected: _selected == 1,
                    onTap: () => setState(() => _selected = 1),
                  ),
                  _RailItem(
                    icon: Icons.sync_rounded,
                    label: 'Sync center',
                    selected: _selected == 2,
                    badge: widget.controller.queue
                        .where((item) => item.status != 'synced')
                        .length,
                    onTap: () => setState(() => _selected = 2),
                  ),
                  if (user.role != UserRole.student)
                    const _RailItem(
                      icon: Icons.people_outline_rounded,
                      label: 'Learners',
                      selected: false,
                    ),
                  if (user.role == UserRole.admin)
                    const _RailItem(
                      icon: Icons.settings_outlined,
                      label: 'Device setup',
                      selected: false,
                    ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .07),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: AppTheme.mint,
                          child: Text(
                            user.name
                                .split(' ')
                                .map((part) => part[0])
                                .take(2)
                                .join(),
                            style: const TextStyle(
                              color: AppTheme.ink,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                user.role.label,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: .55),
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Sign out',
                          onPressed: () {
                            widget.controller.signOut();
                            Navigator.of(context).pushReplacement(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    LoginScreen(controller: widget.controller),
                              ),
                            );
                          },
                          icon: const Icon(
                            Icons.logout_rounded,
                            color: Colors.white70,
                            size: 19,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: AnimatedBuilder(
                animation: widget.controller,
                builder: (context, _) =>
                    IndexedStack(index: _selected, children: pages),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RailItem extends StatelessWidget {
  const _RailItem({
    required this.icon,
    required this.label,
    required this.selected,
    this.badge = 0,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final int badge;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 7),
    child: Material(
      color: selected ? AppTheme.blue : Colors.transparent,
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        borderRadius: BorderRadius.circular(13),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
          child: Row(
            children: [
              Icon(
                icon,
                size: 21,
                color: selected ? Colors.white : Colors.white60,
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    color: selected ? Colors.white : Colors.white60,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  ),
                ),
              ),
              if (badge > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.mint,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '$badge',
                    style: const TextStyle(
                      color: AppTheme.ink,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
