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
  final _globalSearchCtrl = TextEditingController();

  int _tab = 0;
  int _techSegment = 0;
  int _customerSegment = 0;
  int _jobsSegment = 0;
  int _passesSegment = 0;
  int _reviewsSosSegment = 0;
  String _activeNavId = 'command_center';
  String _globalSearch = '';

  @override
  void initState() {
    super.initState();
    AdminSupabaseService.instance.addListener(_onServiceUpdate);
  }

  @override
  void dispose() {
    AdminSupabaseService.instance.removeListener(_onServiceUpdate);
    _globalSearchCtrl.dispose();
    super.dispose();
  }

  void _onServiceUpdate() {
    if (mounted) setState(() {});
  }

  void _jumpTo(int tab, {int segment = 0, String? navId}) {
    setState(() {
      _tab = tab;
      switch (tab) {
        case 0:
          _activeNavId = navId ?? 'command_center';
          break;
        case 1:
          _techSegment = segment;
          _activeNavId = navId ?? (segment == 1 ? 'kyc_review' : 'technicians');
          break;
        case 2:
          _customerSegment = segment;
          _activeNavId = navId ?? 'customers';
          break;
        case 3:
          _jobsSegment = segment;
          _activeNavId = navId ?? 'jobs';
          break;
        case 4:
          _passesSegment = segment;
          _activeNavId =
              navId ?? (segment == 0 ? 'pass_approvals' : 'passes_ledger');
          break;
        case 5:
          _reviewsSosSegment = segment;
          _activeNavId = navId ?? (segment == 1 ? 'sos_support' : 'reviews');
          break;
        default:
          _activeNavId = navId ?? 'controls';
          break;
      }
    });
  }

  void _onGlobalSearchSubmit(String raw) {
    final q = raw.trim().toLowerCase();
    if (q.isEmpty) return;
    final svc = AdminSupabaseService.instance;

    if (svc.workers.any((w) =>
        w.fullName.toLowerCase().contains(q) ||
        w.phone.toLowerCase().contains(q) ||
        w.cnicNumber.toLowerCase().contains(q))) {
      _jumpTo(1, segment: 0);
      return;
    }
    if (svc.customers.any((c) =>
        c.fullName.toLowerCase().contains(q) ||
        c.phone.toLowerCase().contains(q))) {
      _jumpTo(2, segment: 0);
      return;
    }
    if (svc.jobs.any((j) =>
        j.titleEn.toLowerCase().contains(q) ||
        j.customerName.toLowerCase().contains(q) ||
        j.id.toLowerCase().contains(q))) {
      _jumpTo(3, segment: 0);
      return;
    }
    if (svc.passTransactions.any((p) =>
        p.referenceCode.toLowerCase().contains(q) ||
        p.workerName.toLowerCase().contains(q))) {
      _jumpTo(4, segment: 0);
    }
  }

  String _initialsFromEmail(String email) {
    final clean = email.split('@').first.trim();
    if (clean.isEmpty) return 'AD';
    final parts = clean.split(RegExp(r'[._\-\s]+')).where((p) => p.isNotEmpty).toList();
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return clean.substring(0, clean.length >= 2 ? 2 : 1).toUpperCase();
  }

  Widget _buildActiveTab() {
    switch (_tab) {
      case 0:
        return AdminOverviewTab(
          externalSearch: _globalSearch,
          onJumpToTechnicians: (seg) => _jumpTo(1, segment: seg),
          onJumpToCustomers: (seg) => _jumpTo(2, segment: seg),
          onJumpToJobs: (seg) => _jumpTo(3, segment: seg),
          onJumpToPasses: (seg) => _jumpTo(4, segment: seg),
          onJumpToReviewsSos: (seg) => _jumpTo(5, segment: seg),
          onJumpToControls: () => _jumpTo(6),
        );
      case 1:
        return AdminTechniciansTab(
          initialSegment: _techSegment,
          externalSearch: _globalSearch,
        );
      case 2:
        return AdminCustomersTab(
          initialSegment: _customerSegment,
          externalSearch: _globalSearch,
        );
      case 3:
        return AdminJobsTab(
          initialSegment: _jobsSegment,
          externalSearch: _globalSearch,
        );
      case 4:
        return AdminPassesTab(
          initialSegment: _passesSegment,
          externalSearch: _globalSearch,
        );
      case 5:
        return AdminReviewsSosTab(
          initialSegment: _reviewsSosSegment,
          externalSearch: _globalSearch,
        );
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
    final openJobs = svc.jobs.where((j) => j.status == 'open').length;

    final isWide = MediaQuery.of(context).size.width >= 960;

    final groups = [
      const _NavGroup(
        header: 'OVERVIEW',
        items: [
          _NavItem(
            id: 'command_center',
            tab: 0,
            segment: 0,
            icon: Icons.space_dashboard_outlined,
            activeIcon: Icons.space_dashboard,
            label: 'Command Center',
          ),
        ],
      ),
      _NavGroup(
        header: 'WORK QUEUES',
        items: [
          _NavItem(
            id: 'kyc_review',
            tab: 1,
            segment: 1,
            icon: Icons.verified_user_outlined,
            activeIcon: Icons.verified_user,
            label: 'KYC Review',
            badgeCount: pendingKyc,
          ),
          _NavItem(
            id: 'pass_approvals',
            tab: 4,
            segment: 0,
            icon: Icons.receipt_long_outlined,
            activeIcon: Icons.receipt_long,
            label: 'Pass Approvals',
            badgeCount: pendingPasses,
          ),
          _NavItem(
            id: 'sos_support',
            tab: 5,
            segment: 1,
            icon: Icons.sos_outlined,
            activeIcon: Icons.sos,
            label: 'SOS & Support',
            badgeCount: openSos,
          ),
        ],
      ),
      const _NavGroup(
        header: 'PEOPLE',
        items: [
          _NavItem(
            id: 'technicians',
            tab: 1,
            segment: 0,
            icon: Icons.engineering_outlined,
            activeIcon: Icons.engineering,
            label: 'Technicians (Ustads)',
          ),
          _NavItem(
            id: 'customers',
            tab: 2,
            segment: 0,
            icon: Icons.people_outline,
            activeIcon: Icons.people,
            label: 'Customers',
          ),
        ],
      ),
      _NavGroup(
        header: 'OPERATIONS',
        items: [
          _NavItem(
            id: 'jobs',
            tab: 3,
            segment: 0,
            icon: Icons.work_outline,
            activeIcon: Icons.work,
            label: 'Jobs & Dispatch',
            badgeCount: openJobs,
          ),
        ],
      ),
      const _NavGroup(
        header: 'MONEY',
        items: [
          _NavItem(
            id: 'passes_ledger',
            tab: 4,
            segment: 1,
            icon: Icons.payments_outlined,
            activeIcon: Icons.payments,
            label: 'Pass Ledger',
          ),
        ],
      ),
      const _NavGroup(
        header: 'SYSTEM',
        items: [
          _NavItem(
            id: 'reviews',
            tab: 5,
            segment: 0,
            icon: Icons.reviews_outlined,
            activeIcon: Icons.reviews,
            label: 'Review Moderation',
          ),
          _NavItem(
            id: 'controls',
            tab: 6,
            segment: 0,
            icon: Icons.tune_outlined,
            activeIcon: Icons.tune,
            label: 'Controls & Zones',
          ),
        ],
      ),
    ];

    Widget buildSidebar({required bool closeDrawerOnTap}) {
      return Container(
        color: AdminPalette.sidebarBg,
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AdminPalette.orange, AdminPalette.orangeDark],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(11),
                        boxShadow: [
                          BoxShadow(
                            color: AdminPalette.orange.withValues(alpha: 0.35),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.bolt_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 11),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'UstadPlace',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              letterSpacing: -0.2,
                            ),
                          ),
                          Text(
                            'Operations Console',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AdminPalette.sidebarMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Container(height: 1, color: AdminPalette.sidebarSurface),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                  children: [
                    for (final g in groups) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(10, 10, 10, 5),
                        child: Text(
                          g.header,
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.9,
                            color: AdminPalette.sidebarMuted,
                          ),
                        ),
                      ),
                      for (final item in g.items)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 3),
                          child: _SidebarNavTile(
                            item: item,
                            active: _activeNavId == item.id,
                            onTap: () {
                              _jumpTo(
                                item.tab,
                                segment: item.segment,
                                navId: item.id,
                              );
                              if (closeDrawerOnTap &&
                                  Navigator.of(context).canPop()) {
                                Navigator.of(context).pop();
                              }
                            },
                          ),
                        ),
                    ],
                  ],
                ),
              ),
              Container(height: 1, color: AdminPalette.sidebarSurface),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      child: Text(
                        svc.adminEmail,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AdminPalette.sidebarMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    InkWell(
                      onTap: () async {
                        await svc.signOut();
                        widget.onSignedOut();
                      },
                      borderRadius: BorderRadius.circular(11),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: AdminPalette.sidebarSurface,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: const Row(
                          children: [
                            Icon(
                              Icons.logout_rounded,
                              size: 16,
                              color: AdminPalette.sidebarText,
                            ),
                            SizedBox(width: 9),
                            Text(
                              'Sign Out',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AdminPalette.sidebarText,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AdminPalette.canvas,
      drawer: isWide
          ? null
          : Drawer(
              backgroundColor: AdminPalette.sidebarBg,
              child: buildSidebar(closeDrawerOnTap: true),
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
            Expanded(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: TextField(
                  controller: _globalSearchCtrl,
                  onChanged: (v) => setState(() => _globalSearch = v),
                  onSubmitted: _onGlobalSearchSubmit,
                  style: const TextStyle(fontSize: 13),
                  decoration: InputDecoration(
                    hintText: 'Search Ustads, customers, jobs, ref...',
                    hintStyle: const TextStyle(
                      fontSize: 12,
                      color: AdminPalette.mutedInk,
                    ),
                    prefixIcon: const Icon(
                      Icons.search,
                      size: 17,
                      color: AdminPalette.mutedInk,
                    ),
                    suffixIcon: _globalSearch.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            onPressed: () {
                              _globalSearchCtrl.clear();
                              setState(() => _globalSearch = '');
                            },
                            icon: const Icon(Icons.close, size: 16),
                          ),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: svc.isLive
                ? AdminStatusPill.emerald('LIVE')
                : (svc.isDemoMode
                    ? AdminStatusPill.amber('DEMO')
                    : AdminStatusPill.rose('OFFLINE')),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: OutlinedButton.icon(
              onPressed: svc.isLoading ? null : () => svc.refreshSnapshot(),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 34),
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
              icon: svc.isLoading
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.refresh, size: 16),
              label: Text(isWide ? 'Refresh all' : 'Sync'),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Tooltip(
              message: svc.adminEmail,
              child: CircleAvatar(
                radius: 16,
                backgroundColor: AdminPalette.ink,
                child: Text(
                  _initialsFromEmail(svc.adminEmail),
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: isWide
          ? Row(
              children: [
                SizedBox(
                  width: 248,
                  child: buildSidebar(closeDrawerOnTap: false),
                ),
                Expanded(child: _buildActiveTab()),
              ],
            )
          : _buildActiveTab(),
    );
  }
}

class _SidebarNavTile extends StatelessWidget {
  final _NavItem item;
  final bool active;
  final VoidCallback onTap;

  const _SidebarNavTile({
    required this.item,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(11),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
        decoration: BoxDecoration(
          gradient: active
              ? const LinearGradient(
                  colors: [AdminPalette.orange, AdminPalette.orangeDark],
                )
              : null,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Row(
          children: [
            Icon(
              active ? item.activeIcon : item.icon,
              size: 17,
              color: active ? Colors.white : AdminPalette.sidebarText,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                  color: active ? Colors.white : AdminPalette.sidebarText,
                ),
              ),
            ),
            if (item.badgeCount > 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: active
                      ? Colors.white.withValues(alpha: 0.24)
                      : AdminPalette.sidebarSurface,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${item.badgeCount}',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: active ? Colors.white : AdminPalette.orange,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _NavGroup {
  final String header;
  final List<_NavItem> items;

  const _NavGroup({required this.header, required this.items});
}

class _NavItem {
  final String id;
  final int tab;
  final int segment;
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final int badgeCount;

  const _NavItem({
    required this.id,
    required this.tab,
    required this.segment,
    required this.icon,
    required this.activeIcon,
    required this.label,
    this.badgeCount = 0,
  });
}
