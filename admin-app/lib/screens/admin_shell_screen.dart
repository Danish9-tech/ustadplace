import 'package:flutter/material.dart';
import '../services/admin_supabase_service.dart';
import '../theme/admin_theme.dart';
import '../widgets/admin_ui_kit.dart';
import 'admin_fleet_and_jobs.dart';
import 'admin_overview_and_controls.dart';

class AdminShellScreen extends StatefulWidget {
  final VoidCallback onSignedOut;

  const AdminShellScreen({super.key, required this.onSignedOut});

  @override
  State<AdminShellScreen> createState() => _AdminShellScreenState();
}

class _AdminShellScreenState extends State<AdminShellScreen> {
  int _tab = 0;
  int _fleetSegment = 0;
  int _jobsSegment = 0;

  @override
  void initState() {
    super.initState();
    AdminSupabaseService.instance.addListener(_onServiceUpdate);
  }

  @override
  void dispose() {
    AdminSupabaseService.instance.removeListener(_onServiceUpdate);
    super.dispose();
  }

  void _onServiceUpdate() {
    if (mounted) setState(() {});
  }

  Widget _buildActiveTab() {
    switch (_tab) {
      case 0:
        return AdminOverviewTab(
          onJumpToKyc: () => setState(() {
            _tab = 1;
            _fleetSegment = 0;
          }),
          onJumpToPasses: () => setState(() {
            _tab = 1;
            _fleetSegment = 2;
          }),
          onJumpToTickets: () => setState(() {
            _tab = 2;
            _jobsSegment = 3;
          }),
          onJumpToZones: () => setState(() => _tab = 3),
          onJumpToControls: () => setState(() => _tab = 3),
        );
      case 1:
        return AdminFleetKycTab(initialSegment: _fleetSegment);
      case 2:
        return AdminJobsUsersTab(initialSegment: _jobsSegment);
      default:
        return AdminControlsTab(onSignedOut: widget.onSignedOut);
    }
  }

  @override
  Widget build(BuildContext context) {
    final svc = AdminSupabaseService.instance;
    final pendingAlerts = svc.workers.where((w) => w.kycStatus == 'pending').length +
        svc.passTransactions.where((p) => p.status == 'pending').length +
        svc.supportTickets.where((t) => t.status != 'resolved').length;

    final isWide = MediaQuery.of(context).size.width >= 860;

    final navDestinations = [
      const _NavItem(icon: Icons.dashboard_outlined, activeIcon: Icons.dashboard, label: 'Overview'),
      const _NavItem(icon: Icons.verified_user_outlined, activeIcon: Icons.verified_user, label: 'Fleet & KYC'),
      const _NavItem(icon: Icons.work_outline, activeIcon: Icons.work, label: 'Jobs & Users'),
      const _NavItem(icon: Icons.tune_outlined, activeIcon: Icons.tune, label: 'Controls'),
    ];

    return Scaffold(
      backgroundColor: AdminPalette.canvas,
      appBar: AppBar(
        toolbarHeight: 62,
        shape: const Border(bottom: BorderSide(color: AdminPalette.hairline)),
        title: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: AdminPalette.ink,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.shield_outlined, color: Colors.white, size: 17),
            ),
            const SizedBox(width: 10),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'UstadPlace Admin',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                ),
                Text(
                  'Customer & Pro Control Center',
                  style: TextStyle(fontSize: 11, color: AdminPalette.mutedInk),
                ),
              ],
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: svc.isLive
                ? AdminStatusPill.emerald('LIVE')
                : AdminStatusPill.amber(svc.isDemoMode ? 'DEMO' : 'OFFLINE'),
          ),
          if (pendingAlerts > 0)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: AdminStatusPill.rose('$pendingAlerts Queue'),
            ),
          IconButton(
            tooltip: 'Sync now',
            onPressed: svc.isLoading ? null : () => svc.refreshSnapshot(),
            icon: svc.isLoading
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh, size: 20),
          ),
        ],
      ),
      body: isWide
          ? Row(
              children: [
                Container(
                  width: 224,
                  decoration: const BoxDecoration(
                    color: AdminPalette.card,
                    border: Border(right: BorderSide(color: AdminPalette.hairline)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (int i = 0; i < navDestinations.length; i++) ...[
                          InkWell(
                            onTap: () => setState(() => _tab = i),
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                              decoration: BoxDecoration(
                                color: _tab == i ? AdminPalette.ink : Colors.transparent,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    _tab == i ? navDestinations[i].activeIcon : navDestinations[i].icon,
                                    size: 18,
                                    color: _tab == i ? Colors.white : AdminPalette.mutedInk,
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    navDestinations[i].label,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: _tab == i ? Colors.white : AdminPalette.ink,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                        ],
                      ],
                    ),
                  ),
                ),
                Expanded(child: _buildActiveTab()),
              ],
            )
          : _buildActiveTab(),
      bottomNavigationBar: isWide
          ? null
          : Container(
              decoration: const BoxDecoration(
                color: AdminPalette.card,
                border: Border(top: BorderSide(color: AdminPalette.hairline)),
              ),
              child: NavigationBar(
                selectedIndex: _tab,
                backgroundColor: AdminPalette.card,
                indicatorColor: AdminPalette.emeraldSoft,
                elevation: 0,
                onDestinationSelected: (idx) => setState(() => _tab = idx),
                destinations: [
                  for (final item in navDestinations)
                    NavigationDestination(
                      icon: Icon(item.icon),
                      selectedIcon: Icon(item.activeIcon, color: AdminPalette.emerald),
                      label: item.label,
                    ),
                ],
              ),
            ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}
