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
  final _scaffoldKey = GlobalKey<ScaffoldState>();

  int _tab = 0;
  int _techSegment = 0;
  int _customerSegment = 0;
  int _jobsSegment = 0;
  int _passesSegment = 0;
  int _reviewsSosSegment = 0;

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

  void _jumpTo(int tab, {int segment = 0}) {
    setState(() {
      _tab = tab;
      switch (tab) {
        case 1:
          _techSegment = segment;
          break;
        case 2:
          _customerSegment = segment;
          break;
        case 3:
          _jobsSegment = segment;
          break;
        case 4:
          _passesSegment = segment;
          break;
        case 5:
          _reviewsSosSegment = segment;
          break;
      }
    });
  }

  Widget _buildActiveTab() {
    switch (_tab) {
      case 0:
        return AdminOverviewTab(
          onJumpToTechnicians: (seg) => _jumpTo(1, segment: seg),
          onJumpToCustomers: (seg) => _jumpTo(2, segment: seg),
          onJumpToJobs: (seg) => _jumpTo(3, segment: seg),
          onJumpToPasses: (seg) => _jumpTo(4, segment: seg),
          onJumpToReviewsSos: (seg) => _jumpTo(5, segment: seg),
          onJumpToControls: () => _jumpTo(6),
        );
      case 1:
        return AdminTechniciansTab(initialSegment: _techSegment);
      case 2:
        return AdminCustomersTab(initialSegment: _customerSegment);
      case 3:
        return AdminJobsTab(initialSegment: _jobsSegment);
      case 4:
        return AdminPassesTab(initialSegment: _passesSegment);
      case 5:
        return AdminReviewsSosTab(initialSegment: _reviewsSosSegment);
      default:
        return AdminControlsTab(onSignedOut: widget.onSignedOut);
    }
  }

  @override
  Widget build(BuildContext context) {
    final svc = AdminSupabaseService.instance;
    final pendingKyc = svc.workers.where((w) => w.kycStatus == 'pending').length;
    final pendingPasses =
        svc.passTransactions.where((p) => p.status == 'pending').length;
    final openSos =
        svc.supportTickets.where((t) => t.status != 'resolved').length;
    final pendingAlerts = pendingKyc + pendingPasses + openSos;

    final isWide = MediaQuery.of(context).size.width >= 900;

    final navDestinations = [
      const _NavItem(
        icon: Icons.dashboard_outlined,
        activeIcon: Icons.dashboard,
        label: 'Overview',
      ),
      _NavItem(
        icon: Icons.engineering_outlined,
        activeIcon: Icons.engineering,
        label: 'Technicians (Ustads)',
        badgeCount: pendingKyc,
      ),
      const _NavItem(
        icon: Icons.people_outline,
        activeIcon: Icons.people,
        label: 'Customers',
      ),
      _NavItem(
        icon: Icons.work_outline,
        activeIcon: Icons.work,
        label: 'Jobs',
        badgeCount: svc.jobs.where((j) => j.isActive).length,
      ),
      _NavItem(
        icon: Icons.payments_outlined,
        activeIcon: Icons.payments,
        label: 'Passes & Payments',
        badgeCount: pendingPasses,
      ),
      _NavItem(
        icon: Icons.reviews_outlined,
        activeIcon: Icons.reviews,
        label: 'Reviews & SOS',
        badgeCount: openSos,
      ),
      const _NavItem(
        icon: Icons.tune_outlined,
        activeIcon: Icons.tune,
        label: 'Controls',
      ),
    ];

    Widget buildNavList({required bool closeDrawerOnTap}) {
      return ListView(
        padding: const EdgeInsets.all(12),
        children: [
          for (int i = 0; i < navDestinations.length; i++) ...[
            InkWell(
              onTap: () {
                setState(() => _tab = i);
                if (closeDrawerOnTap && Navigator.of(context).canPop()) {
                  Navigator.of(context).pop();
                }
              },
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                decoration: BoxDecoration(
                  color: _tab == i ? AdminPalette.ink : Colors.transparent,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Icon(
                      _tab == i
                          ? navDestinations[i].activeIcon
                          : navDestinations[i].icon,
                      size: 18,
                      color: _tab == i ? Colors.white : AdminPalette.mutedInk,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        navDestinations[i].label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: _tab == i ? Colors.white : AdminPalette.ink,
                        ),
                      ),
                    ),
                    if (navDestinations[i].badgeCount > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: _tab == i
                              ? Colors.white.withValues(alpha: 0.2)
                              : AdminPalette.amberSoft,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '${navDestinations[i].badgeCount}',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: _tab == i
                                ? Colors.white
                                : AdminPalette.amber,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
          ],
        ],
      );
    }

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AdminPalette.canvas,
      drawer: isWide
          ? null
          : Drawer(
              backgroundColor: AdminPalette.card,
              child: SafeArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Padding(
                      padding: EdgeInsets.fromLTRB(16, 14, 16, 6),
                      child: Text(
                        'UstadPlace Operations',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const Divider(color: AdminPalette.hairline, height: 1),
                    Expanded(child: buildNavList(closeDrawerOnTap: true)),
                  ],
                ),
              ),
            ),
      appBar: AppBar(
        toolbarHeight: 62,
        shape: const Border(bottom: BorderSide(color: AdminPalette.hairline)),
        leading: isWide
            ? null
            : IconButton(
                tooltip: 'Navigation menu',
                onPressed: () => _scaffoldKey.currentState?.openDrawer(),
                icon: const Icon(Icons.menu),
              ),
        title: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: AdminPalette.ink,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.shield_outlined,
                  color: Colors.white, size: 17),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'UstadPlace Admin',
                    overflow: TextOverflow.ellipsis,
                    style:
                        TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                  Text(
                    navDestinations[_tab].label,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 11, color: AdminPalette.mutedInk),
                  ),
                ],
              ),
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
                  width: 236,
                  decoration: const BoxDecoration(
                    color: AdminPalette.card,
                    border:
                        Border(right: BorderSide(color: AdminPalette.hairline)),
                  ),
                  child: buildNavList(closeDrawerOnTap: false),
                ),
                Expanded(child: _buildActiveTab()),
              ],
            )
          : _buildActiveTab(),
    );
  }
}

class _NavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final int badgeCount;

  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    this.badgeCount = 0,
  });
}
