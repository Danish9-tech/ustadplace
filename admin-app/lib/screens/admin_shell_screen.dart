import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../config/admin_config.dart';
import '../models/admin_models.dart';
import '../services/admin_supabase_service.dart';
import '../theme/admin_theme.dart';
import '../widgets/admin_ui_kit.dart';
import 'admin_fleet_and_jobs.dart';
import 'admin_operations_tabs.dart';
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
  final Set<String> _collapsedGroups = {};
  bool _sidebarCollapsed = false;

  int _tab = 0;
  // Tab indices:
  // 0 = Command Center, 1 = Technicians, 2 = Customers, 3 = Jobs,
  // 4 = Passes, 5 = Reviews & SOS, 6 = Controls,
  // 7 = Live Dispatch, 8 = Zones & Trades, 9 = Revenue,
  // 10 = Broadcasts, 11 = Admins & Roles, 12 = Audit Log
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
    AdminThemeController.instance.addListener(_onServiceUpdate);
  }

  @override
  void dispose() {
    AdminSupabaseService.instance.removeListener(_onServiceUpdate);
    AdminThemeController.instance.removeListener(_onServiceUpdate);
    _globalSearchCtrl.dispose();
    super.dispose();
  }

  void _onServiceUpdate() {
    if (!mounted) return;
    final svc = AdminSupabaseService.instance;
    final banner = svc.latestDutyBanner;
    if (banner != null) {
      svc.clearDutyBanner();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 3),
              content: Text('Live Duty Update: $banner'),
            ),
          );
      });
    }
    setState(() {});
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
              navId ?? (segment == 0 ? 'payment_approvals' : 'pass_ledger');
          break;
        case 5:
          _reviewsSosSegment = segment;
          _activeNavId =
              navId ?? (segment == 1 ? 'support_sos' : 'review_moderation');
          break;
        case 6:
          _activeNavId = navId ?? 'controls';
          break;
        case 7:
          _activeNavId = navId ?? 'live_dispatch';
          break;
        case 8:
          _activeNavId = navId ?? 'zones_trades';
          break;
        case 9:
          _activeNavId = navId ?? 'revenue';
          break;
        case 10:
          _activeNavId = navId ?? 'broadcasts';
          break;
        case 11:
          _activeNavId = navId ?? 'admins_roles';
          break;
        case 12:
          _activeNavId = navId ?? 'audit_log';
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
      _jumpTo(1, segment: 0, navId: 'technicians');
      return;
    }
    if (svc.customers.any((c) =>
        c.fullName.toLowerCase().contains(q) ||
        c.phone.toLowerCase().contains(q))) {
      _jumpTo(2, segment: 0, navId: 'customers');
      return;
    }
    if (svc.jobs.any((j) =>
        j.titleEn.toLowerCase().contains(q) ||
        j.customerName.toLowerCase().contains(q) ||
        j.id.toLowerCase().contains(q))) {
      _jumpTo(3, segment: 0, navId: 'jobs');
      return;
    }
    if (svc.passTransactions.any((p) =>
        p.referenceCode.toLowerCase().contains(q) ||
        p.workerName.toLowerCase().contains(q))) {
      _jumpTo(4, segment: 0, navId: 'payment_approvals');
    }
  }

  Future<void> _openQuickCommandPalette() async {
    final ctrl = TextEditingController(text: _globalSearch);
    String query = _globalSearch;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final svc = AdminSupabaseService.instance;
          final q = query.trim().toLowerCase();
          final workerHits = svc.workers
              .where((w) =>
                  q.isEmpty ||
                  w.fullName.toLowerCase().contains(q) ||
                  w.phone.toLowerCase().contains(q) ||
                  w.cnicNumber.toLowerCase().contains(q))
              .take(4)
              .toList();
          final customerHits = svc.customers
              .where((c) =>
                  q.isEmpty ||
                  c.fullName.toLowerCase().contains(q) ||
                  c.phone.toLowerCase().contains(q))
              .take(3)
              .toList();
          final jobHits = svc.jobs
              .where((j) =>
                  q.isEmpty ||
                  j.titleEn.toLowerCase().contains(q) ||
                  j.customerName.toLowerCase().contains(q) ||
                  j.id.toLowerCase().contains(q))
              .take(4)
              .toList();
          final txHits = svc.passTransactions
              .where((t) =>
                  q.isEmpty ||
                  t.referenceCode.toLowerCase().contains(q) ||
                  t.workerName.toLowerCase().contains(q))
              .take(3)
              .toList();

          return AlertDialog(
            backgroundColor: AdminPalette.card,
            title: const Row(
              children: [
                Icon(Icons.search, size: 18, color: AdminPalette.orange),
                SizedBox(width: 8),
                Text(
                  'Quick Search (Ctrl+K)',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                ),
              ],
            ),
            content: SizedBox(
              width: 520,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: ctrl,
                      autofocus: true,
                      onChanged: (v) => setModalState(() => query = v),
                      decoration: const InputDecoration(
                        hintText:
                            'Search name, phone, CNIC, job ID, or TX ref...',
                        prefixIcon: Icon(Icons.search, size: 17),
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (workerHits.isNotEmpty) ...[
                      Text(
                        'TECHNICIANS',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: AdminPalette.mutedInk,
                        ),
                      ),
                      const SizedBox(height: 4),
                      for (final w in workerHits)
                        ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.engineering_outlined,
                              size: 16, color: AdminPalette.emerald),
                          title: Text(w.fullName,
                              style: const TextStyle(
                                  fontSize: 12.5, fontWeight: FontWeight.w700)),
                          subtitle: Text('${w.trade} • ${w.phone}',
                              style: const TextStyle(fontSize: 11)),
                          onTap: () {
                            Navigator.of(ctx).pop();
                            _globalSearchCtrl.text = w.fullName;
                            setState(() => _globalSearch = w.fullName);
                            _jumpTo(1, segment: 0, navId: 'technicians');
                          },
                        ),
                    ],
                    if (customerHits.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        'CUSTOMERS',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: AdminPalette.mutedInk,
                        ),
                      ),
                      for (final c in customerHits)
                        ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.person_outline,
                              size: 16, color: AdminPalette.sky),
                          title: Text(c.fullName,
                              style: const TextStyle(
                                  fontSize: 12.5, fontWeight: FontWeight.w700)),
                          subtitle: Text(c.phone,
                              style: const TextStyle(fontSize: 11)),
                          onTap: () {
                            Navigator.of(ctx).pop();
                            _globalSearchCtrl.text = c.fullName;
                            setState(() => _globalSearch = c.fullName);
                            _jumpTo(2, segment: 0, navId: 'customers');
                          },
                        ),
                    ],
                    if (jobHits.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        'JOBS',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: AdminPalette.mutedInk,
                        ),
                      ),
                      for (final j in jobHits)
                        ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.work_outline,
                              size: 16, color: AdminPalette.orange),
                          title: Text(j.titleEn,
                              style: const TextStyle(
                                  fontSize: 12.5, fontWeight: FontWeight.w700)),
                          subtitle: Text('${j.customerName} • ${j.status}',
                              style: const TextStyle(fontSize: 11)),
                          onTap: () {
                            Navigator.of(ctx).pop();
                            _globalSearchCtrl.text = j.titleEn;
                            setState(() => _globalSearch = j.titleEn);
                            _jumpTo(3, segment: 0, navId: 'jobs');
                          },
                        ),
                    ],
                    if (txHits.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        'PASS PAYMENTS',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: AdminPalette.mutedInk,
                        ),
                      ),
                      for (final tx in txHits)
                        ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.payments_outlined,
                              size: 16, color: AdminPalette.indigo),
                          title: Text(
                            '${tx.workerName} • ${tx.referenceCode}',
                            style: const TextStyle(
                                fontSize: 12.5, fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                              '${formatPkr(tx.amountPkr)} • ${tx.status}',
                              style: const TextStyle(fontSize: 11)),
                          onTap: () {
                            Navigator.of(ctx).pop();
                            _globalSearchCtrl.text = tx.referenceCode;
                            setState(() => _globalSearch = tx.referenceCode);
                            _jumpTo(4, segment: 0, navId: 'payment_approvals');
                          },
                        ),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Close'),
              ),
            ],
          );
        },
      ),
    );
  }

  String _initialsFromEmail(String email) {
    final clean = email.split('@').first.trim();
    if (clean.isEmpty) return 'AD';
    final parts =
        clean.split(RegExp(r'[._\-\s]+')).where((p) => p.isNotEmpty).toList();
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
          onJumpToLiveDispatch: () => _jumpTo(7, navId: 'live_dispatch'),
          onJumpToZonesTrades: () => _jumpTo(8, navId: 'zones_trades'),
          onJumpToRevenue: () => _jumpTo(9, navId: 'revenue'),
          onJumpToAuditLog: () => _jumpTo(12, navId: 'audit_log'),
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
      case 6:
        return AdminControlsTab(onSignedOut: widget.onSignedOut);
      case 7:
        return AdminLiveDispatchTab(externalSearch: _globalSearch);
      case 8:
        return AdminZonesTradesTab(onJumpToControls: () => _jumpTo(6));
      case 9:
        return const AdminRevenueTab();
      case 10:
        return const AdminBroadcastsTab();
      case 11:
        return const AdminRolesTab();
      default:
        return AdminAuditLogTab(externalSearch: _globalSearch);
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
    final pendingReviews =
        svc.reviews.where((r) => r.moderationStatus == 'pending').length;
    final openJobs = svc.jobs.where((j) => j.status == 'open').length;
    final expiringSoonCount =
        svc.workers.where((w) => w.isPassExpiringSoon).length;

    void openAlertsDialog() {
      showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AdminPalette.card,
          title: const Row(
            children: [
              Icon(Icons.notifications_active_outlined,
                  size: 18, color: AdminPalette.orange),
              SizedBox(width: 8),
              Text(
                'Live Alerts & Activity',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
              ),
            ],
          ),
          content: SizedBox(
            width: 440,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: AdminStatusPill.amber('$pendingKyc'),
                    title: const Text('KYC Verification Pending',
                        style: TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w700)),
                    trailing: const Icon(Icons.chevron_right, size: 16),
                    onTap: () {
                      Navigator.of(ctx).pop();
                      _jumpTo(1, segment: 1, navId: 'kyc_review');
                    },
                  ),
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: AdminStatusPill.orange('$pendingPasses'),
                    title: const Text('Pass Payments Pending Approval',
                        style: TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w700)),
                    trailing: const Icon(Icons.chevron_right, size: 16),
                    onTap: () {
                      Navigator.of(ctx).pop();
                      _jumpTo(4, segment: 0, navId: 'payment_approvals');
                    },
                  ),
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: AdminStatusPill.rose('$openSos'),
                    title: const Text('Open SOS & Safety Tickets',
                        style: TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w700)),
                    trailing: const Icon(Icons.chevron_right, size: 16),
                    onTap: () {
                      Navigator.of(ctx).pop();
                      _jumpTo(5, segment: 1, navId: 'support_sos');
                    },
                  ),
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: AdminStatusPill.teal('$expiringSoonCount'),
                    title: const Text('Passes Expiring Within 48h',
                        style: TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w700)),
                    trailing: const Icon(Icons.chevron_right, size: 16),
                    onTap: () {
                      Navigator.of(ctx).pop();
                      _jumpTo(4, segment: 3, navId: 'pass_ledger');
                    },
                  ),
                  const Divider(height: 18),
                  Text(
                    'RECENT DUTY & APP SYNC',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: AdminPalette.mutedInk,
                    ),
                  ),
                  const SizedBox(height: 6),
                  if (svc.liveActivity.isEmpty)
                    Text(
                      'No recent transitions detected yet.',
                      style: TextStyle(
                          fontSize: 12, color: AdminPalette.mutedInk),
                    )
                  else
                    for (final ev in svc.liveActivity.take(5))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(
                          '• ${ev.actorName}: ${ev.action} (${ev.reason})',
                          style: TextStyle(
                            fontSize: 12,
                            color: AdminPalette.ink,
                          ),
                        ),
                      ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                _jumpTo(12, navId: 'audit_log');
              },
              child: const Text('Open Audit Log'),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    }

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
            id: 'payment_approvals',
            tab: 4,
            segment: 0,
            icon: Icons.receipt_long_outlined,
            activeIcon: Icons.receipt_long,
            label: 'Payment Approvals',
            badgeCount: pendingPasses,
          ),
          _NavItem(
            id: 'support_sos',
            tab: 5,
            segment: 1,
            icon: Icons.sos_outlined,
            activeIcon: Icons.sos,
            label: 'Support & SOS',
            badgeCount: openSos,
          ),
          _NavItem(
            id: 'review_moderation',
            tab: 5,
            segment: 0,
            icon: Icons.star_outline_rounded,
            activeIcon: Icons.star_rounded,
            label: 'Review Moderation',
            badgeCount: pendingReviews,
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
            label: 'Technicians',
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
            label: 'Jobs',
          ),
          _NavItem(
            id: 'live_dispatch',
            tab: 7,
            segment: 0,
            icon: Icons.sensors,
            activeIcon: Icons.sensors,
            label: 'Live Dispatch',
            badgeCount: openJobs,
          ),
          const _NavItem(
            id: 'zones_trades',
            tab: 8,
            segment: 0,
            icon: Icons.place_outlined,
            activeIcon: Icons.place,
            label: 'Zones & Trades',
          ),
        ],
      ),
      const _NavGroup(
        header: 'MONEY',
        items: [
          _NavItem(
            id: 'pass_ledger',
            tab: 4,
            segment: 1,
            icon: Icons.credit_card_outlined,
            activeIcon: Icons.credit_card,
            label: 'Pass Ledger',
          ),
          _NavItem(
            id: 'revenue',
            tab: 9,
            segment: 0,
            icon: Icons.trending_up_rounded,
            activeIcon: Icons.trending_up_rounded,
            label: 'Revenue',
          ),
        ],
      ),
      const _NavGroup(
        header: 'COMMUNICATION',
        items: [
          _NavItem(
            id: 'broadcasts',
            tab: 10,
            segment: 0,
            icon: Icons.campaign_outlined,
            activeIcon: Icons.campaign,
            label: 'Broadcasts',
          ),
        ],
      ),
      const _NavGroup(
        header: 'SYSTEM',
        items: [
          _NavItem(
            id: 'controls',
            tab: 6,
            segment: 0,
            icon: Icons.tune_outlined,
            activeIcon: Icons.tune,
            label: 'Controls',
          ),
          _NavItem(
            id: 'admins_roles',
            tab: 11,
            segment: 0,
            icon: Icons.admin_panel_settings_outlined,
            activeIcon: Icons.admin_panel_settings,
            label: 'Admins & Roles',
          ),
          _NavItem(
            id: 'audit_log',
            tab: 12,
            segment: 0,
            icon: Icons.history_rounded,
            activeIcon: Icons.history_rounded,
            label: 'Audit Log',
          ),
        ],
      ),
    ];

    Widget buildSidebar({
      required bool closeDrawerOnTap,
      required bool compactRail,
    }) {
      return Container(
        decoration: const BoxDecoration(
          color: AdminPalette.sidebarBg,
          border: Border(right: BorderSide(color: AdminPalette.sidebarHairline)),
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(
                  compactRail ? 10 : 12,
                  10,
                  compactRail ? 10 : 10,
                  10,
                ),
                child: Row(
                  mainAxisAlignment: compactRail
                      ? MainAxisAlignment.center
                      : MainAxisAlignment.spaceBetween,
                  children: [
                    if (!compactRail) ...[
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [
                              AdminPalette.orange,
                              AdminPalette.orangeDark,
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.bolt_rounded,
                          color: Colors.white,
                          size: 17,
                        ),
                      ),
                      const SizedBox(width: 9),
                      const Expanded(
                        child: Text(
                          'UstadPlace',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                    ],
                    if (!closeDrawerOnTap)
                      IconButton(
                        tooltip: compactRail ? 'Expand sidebar' : 'Collapse sidebar',
                        onPressed: () =>
                            setState(() => _sidebarCollapsed = !_sidebarCollapsed),
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints:
                            const BoxConstraints(minWidth: 28, minHeight: 28),
                        icon: Icon(
                          compactRail
                              ? Icons.chevron_right_rounded
                              : Icons.menu_open_rounded,
                          size: 18,
                          color: AdminPalette.sidebarText,
                        ),
                      ),
                  ],
                ),
              ),
              Container(height: 1, color: AdminPalette.sidebarHairline),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.fromLTRB(
                    compactRail ? 8 : 10,
                    4,
                    compactRail ? 8 : 10,
                    4,
                  ),
                  children: [
                    for (final g in groups) ...[
                      if (!compactRail)
                        InkWell(
                          onTap: () {
                            setState(() {
                              if (_collapsedGroups.contains(g.header)) {
                                _collapsedGroups.remove(g.header);
                              } else {
                                _collapsedGroups.add(g.header);
                              }
                            });
                          },
                          borderRadius: BorderRadius.circular(6),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(8, 4, 8, 1.5),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    g.header,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.9,
                                      color: AdminPalette.sidebarMuted,
                                    ),
                                  ),
                                ),
                                Icon(
                                  _collapsedGroups.contains(g.header)
                                      ? Icons.keyboard_arrow_right
                                      : Icons.keyboard_arrow_down,
                                  size: 12,
                                  color: AdminPalette.sidebarMuted,
                                ),
                              ],
                            ),
                          ),
                        ),
                      if (compactRail || !_collapsedGroups.contains(g.header))
                        for (final item in g.items)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 1.5),
                            child: _SidebarNavTile(
                              item: item,
                              active: _activeNavId == item.id,
                              compactRail: compactRail,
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
              Container(height: 1, color: AdminPalette.sidebarHairline),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  compactRail ? 8 : 10,
                  6,
                  compactRail ? 8 : 10,
                  8,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Tooltip(
                      message: 'Sign out',
                      child: InkWell(
                        onTap: () async {
                          await svc.signOut();
                          widget.onSignedOut();
                        },
                        borderRadius: BorderRadius.circular(10),
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: compactRail ? 0 : 8,
                            vertical: 6,
                          ),
                          child: Row(
                            mainAxisAlignment: compactRail
                                ? MainAxisAlignment.center
                                : MainAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.logout_rounded,
                                size: 15,
                                color: AdminPalette.sidebarText,
                              ),
                              if (!compactRail) ...[
                                const SizedBox(width: 8),
                                const Text(
                                  'Sign out',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AdminPalette.sidebarText,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (!compactRail)
                      const Padding(
                        padding:
                            EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        child: Text(
                          'OPS CONSOLE · UNIFIED',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                            color: AdminPalette.sidebarMuted,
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

    final totalPendingAlerts = pendingKyc + pendingPasses + openSos;

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyK, control: true):
            _openQuickCommandPalette,
        const SingleActivator(LogicalKeyboardKey.keyK, meta: true):
            _openQuickCommandPalette,
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          key: _scaffoldKey,
          backgroundColor: AdminPalette.canvas,
          drawer: isWide
              ? null
              : Drawer(
                  backgroundColor: AdminPalette.sidebarBg,
                  child: buildSidebar(
                    closeDrawerOnTap: true,
                    compactRail: false,
                  ),
                ),
          appBar: AppBar(
            toolbarHeight: 58,
            backgroundColor: AdminPalette.topbarBg,
            foregroundColor: AdminPalette.ink,
            shape: Border(
              bottom: BorderSide(color: AdminPalette.hairline),
            ),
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
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: TextField(
                        controller: _globalSearchCtrl,
                        onChanged: (v) => setState(() => _globalSearch = v),
                        onSubmitted: _onGlobalSearchSubmit,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AdminPalette.ink,
                        ),
                        decoration: InputDecoration(
                          hintText:
                              'Search name, phone, CNIC, job ID, TX ref...',
                          prefixIcon: const Icon(
                            Icons.search,
                            size: 16,
                            color: AdminPalette.sidebarMuted,
                          ),
                          suffixIcon: _globalSearch.isNotEmpty
                              ? IconButton(
                                  tooltip: 'Clear',
                                  onPressed: () {
                                    _globalSearchCtrl.clear();
                                    setState(() => _globalSearch = '');
                                  },
                                  icon: const Icon(Icons.close, size: 15),
                                )
                              : InkWell(
                                  onTap: _openQuickCommandPalette,
                                  child: Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: Center(
                                      widthFactor: 1,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AdminPalette.subtleSurface,
                                          borderRadius:
                                              BorderRadius.circular(5),
                                          border: Border.all(
                                              color:
                                                  AdminPalette.hairlineStrong),
                                        ),
                                        child: Text(
                                          'Ctrl+K',
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w700,
                                            color: AdminPalette.mutedInk,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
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
                child: svc.isDemoMode
                    ? AdminStatusPill.amber('DEMO')
                    : (AdminConfig.isProduction
                        ? AdminStatusPill.rose('PRODUCTION')
                        : AdminStatusPill.sky(AdminConfig.envLabel)),
              ),
              IconButton(
                tooltip: 'Sync all tables',
                onPressed: svc.isLoading ? null : () => svc.refreshSnapshot(),
                icon: svc.isLoading
                    ? const SizedBox(
                        width: 15,
                        height: 15,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh, size: 18),
              ),
              IconButton(
                tooltip: totalPendingAlerts > 0
                    ? '$totalPendingAlerts pending queue alerts'
                    : 'Live Alerts & Queue Overview',
                onPressed: openAlertsDialog,
                icon: totalPendingAlerts > 0
                    ? Badge(
                        label: Text('$totalPendingAlerts'),
                        backgroundColor: AdminPalette.orange,
                        child: const Icon(Icons.notifications_none, size: 19),
                      )
                    : const Icon(Icons.notifications_none, size: 19),
              ),
              IconButton(
                tooltip: AdminPalette.isDark
                    ? 'Switch to Light Mode'
                    : 'Switch to Dark Mode',
                onPressed: () {
                  AdminThemeController.instance.toggle();
                },
                icon: Icon(
                  AdminPalette.isDark
                      ? Icons.light_mode_outlined
                      : Icons.dark_mode_outlined,
                  size: 18,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: svc.isLive
                    ? AdminStatusPill.emerald('LIVE')
                    : (svc.isDemoMode
                        ? AdminStatusPill.amber('DEMO')
                        : AdminStatusPill.rose('OFFLINE')),
              ),
              Padding(
                padding: const EdgeInsets.only(right: 14, left: 4),
                child: PopupMenuButton<String>(
                  tooltip: svc.adminEmail,
                  color: AdminPalette.card,
                  onSelected: (val) async {
                    if (val == 'roles') {
                      _jumpTo(11, navId: 'admins_roles');
                    } else if (val == 'controls') {
                      _jumpTo(6, navId: 'controls');
                    } else if (val == 'audit') {
                      _jumpTo(12, navId: 'audit_log');
                    } else if (val == 'signout') {
                      await svc.signOut();
                      widget.onSignedOut();
                    }
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem<String>(
                      enabled: false,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            svc.adminEmail,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: AdminPalette.ink,
                            ),
                          ),
                          Text(
                            'Role: Admin • ${AdminConfig.envLabel}',
                            style: TextStyle(
                              fontSize: 10.5,
                              color: AdminPalette.mutedInk,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const PopupMenuDivider(),
                    const PopupMenuItem(
                      value: 'roles',
                      child: Text('Admins & Roles'),
                    ),
                    const PopupMenuItem(
                      value: 'controls',
                      child: Text('Platform Controls'),
                    ),
                    const PopupMenuItem(
                      value: 'audit',
                      child: Text('Audit Log'),
                    ),
                    const PopupMenuDivider(),
                    const PopupMenuItem(
                      value: 'signout',
                      child: Text(
                        'Sign out',
                        style: TextStyle(color: AdminPalette.rose),
                      ),
                    ),
                  ],
                  child: CircleAvatar(
                    radius: 15,
                    backgroundColor: AdminPalette.subtleSurface,
                    child: Text(
                      _initialsFromEmail(svc.adminEmail),
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: AdminPalette.ink,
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
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      width: _sidebarCollapsed ? 62 : 228,
                      child: buildSidebar(
                        closeDrawerOnTap: false,
                        compactRail: _sidebarCollapsed,
                      ),
                    ),
                    Expanded(child: _buildActiveTab()),
                  ],
                )
              : _buildActiveTab(),
        ),
      ),
    );
  }
}

class _SidebarNavTile extends StatelessWidget {
  final _NavItem item;
  final bool active;
  final bool compactRail;
  final VoidCallback onTap;

  const _SidebarNavTile({
    required this.item,
    required this.active,
    this.compactRail = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tooltipMsg = item.badgeCount > 0
        ? '${item.label} (${item.badgeCount})'
        : item.label;

    final tile = InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: EdgeInsets.symmetric(
          horizontal: compactRail ? 0 : 10,
          vertical: compactRail ? 7 : 4.5,
        ),
        decoration: BoxDecoration(
          gradient: active
              ? const LinearGradient(
                  colors: [AdminPalette.orange, AdminPalette.orangeDark],
                )
              : null,
          borderRadius: BorderRadius.circular(10),
        ),
        child: compactRail
            ? Center(
                child: Icon(
                  active ? item.activeIcon : item.icon,
                  size: 17,
                  color: active ? Colors.white : AdminPalette.sidebarText,
                ),
              )
            : Row(
                children: [
                  Icon(
                    active ? item.activeIcon : item.icon,
                    size: 15,
                    color: active ? Colors.white : AdminPalette.sidebarText,
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      item.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                        color: active ? Colors.white : AdminPalette.sidebarText,
                      ),
                    ),
                  ),
                  if (item.badgeCount > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 1),
                      decoration: BoxDecoration(
                        color: active
                            ? Colors.white.withValues(alpha: 0.22)
                            : AdminPalette.sidebarSurface,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '${item.badgeCount}',
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          color: active ? Colors.white : AdminPalette.orange,
                        ),
                      ),
                    ),
                ],
              ),
      ),
    );

    if (compactRail) {
      return Tooltip(message: tooltipMsg, child: tile);
    }
    return tile;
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
