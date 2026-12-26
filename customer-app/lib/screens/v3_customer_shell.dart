import 'package:flutter/material.dart';
import '../models/marketplace_models.dart';
import '../services/supabase_service.dart';
import '../theme/ustad_theme.dart';
import 'active_job_screen.dart';
import 'post_job_screen.dart';
import 'receipt_history_screen.dart';

/// BRAND-NEW V3 Customer Experience (Bento Architecture + Responsive Sidebar / Floating Dock).
/// Completely replaces the old RadarHomeScreen layout while keeping 100% live Supabase streams
/// and strict PRD v1.1 rules (Request -> Inspect & Agree -> Digital Receipt).
class V3CustomerShell extends StatefulWidget {
  final bool isUrdu;
  final bool isDark;
  final VoidCallback onToggleLanguage;
  final VoidCallback onToggleTheme;
  final VoidCallback onSignedOut;

  const V3CustomerShell({
    super.key,
    required this.isUrdu,
    required this.isDark,
    required this.onToggleLanguage,
    required this.onToggleTheme,
    required this.onSignedOut,
  });

  @override
  State<V3CustomerShell> createState() => _V3CustomerShellState();
}

class _V3CustomerShellState extends State<V3CustomerShell> {
  int _tab = 0; // 0 Discover | 1 Visits | 2 Receipts | 3 Account
  TradeCategory? _selectedTrade;
  String _zoneId = 'johar-7';
  String _zoneLabel = 'Gulistan-e-Johar Block 7';
  List<WorkerPreview> _workers = const [];
  List<JobRequest> _myJobs = const [];
  String _customerName = 'Welcome back';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final profile =
          await CustomerSupabaseService.instance.fetchMyCustomerProfile();
      final workers = await CustomerSupabaseService.instance.fetchNearbyWorkers(
        lat: 24.9180,
        lng: 67.1292,
      );
      final jobs = await CustomerSupabaseService.instance.fetchMyJobs();
      if (!mounted) return;
      setState(() {
        if ((profile?.fullName ?? '').trim().isNotEmpty) {
          _customerName = profile!.fullName.trim();
        }
        _workers = workers;
        _myJobs = jobs;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _openRequest({TradeCategory? trade, String? directWorkerId}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PostJobScreen(
          initialTrade: trade ?? TradeCategory.electrician,
          directWorkerId: directWorkerId,
          zoneId: _zoneId,
          lat: 24.9180,
          lng: 67.1292,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 900;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final canvas = isDark ? const Color(0xFF0B0F17) : const Color(0xFFF6F8FB);

    final body = IndexedStack(
      index: _tab,
      children: [
        _buildDiscoverView(context, isWide: isWide),
        _buildVisitsView(context),
        const ReceiptHistoryScreen(),
        _buildAccountView(context),
      ],
    );

    if (isWide) {
      return Scaffold(
        backgroundColor: canvas,
        body: Row(
          children: [
            _V3CustomerSidebar(
              selectedIndex: _tab,
              isDark: isDark,
              isUrdu: widget.isUrdu,
              onSelect: (i) => setState(() => _tab = i),
              onToggleTheme: widget.onToggleTheme,
              onToggleLanguage: widget.onToggleLanguage,
              onNewRequest: () => _openRequest(),
            ),
            Expanded(child: body),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: canvas,
      body: Stack(
        children: [
          Positioned.fill(child: body),
          Positioned(
            left: 16,
            right: 16,
            bottom: 14,
            child: SafeArea(
              top: false,
              child: _FloatingCapsuleDock(
                selectedIndex: _tab,
                isDark: isDark,
                items: const [
                  (Icons.explore_outlined, Icons.explore_rounded, 'Discover'),
                  (Icons.work_history_outlined, Icons.work_history_rounded, 'Visits'),
                  (Icons.receipt_long_outlined, Icons.receipt_long_rounded, 'Receipts'),
                  (Icons.person_outline_rounded, Icons.person_rounded, 'Account'),
                ],
                onSelect: (i) => setState(() => _tab = i),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDiscoverView(BuildContext context, {required bool isWide}) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final surface = isDark ? const Color(0xFF131A26) : Colors.white;
    final border = isDark ? const Color(0xFF232D3F) : const Color(0xFFE5E9F0);
    final muted = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    final onlineWorkers = _workers.where((w) => w.isOnline && !w.isBusy).toList();
    final filteredWorkers = _selectedTrade == null
        ? onlineWorkers
        : onlineWorkers.where((w) => w.trade == _selectedTrade).toList();

    final trades = [
      (TradeCategory.electrician, Icons.bolt_rounded, 'Electrician', const Color(0xFF0A7E74)),
      (TradeCategory.plumber, Icons.water_drop_rounded, 'Plumber', const Color(0xFF2563EB)),
      (TradeCategory.acTech, Icons.ac_unit_rounded, 'AC Repair', const Color(0xFF0284C7)),
      (TradeCategory.carpenter, Icons.handyman_rounded, 'Carpenter', const Color(0xFFD97706)),
      (TradeCategory.painter, Icons.format_paint_rounded, 'Painter', const Color(0xFF7C3AED)),
      (TradeCategory.sanitary, Icons.plumbing_rounded, 'Sanitary', const Color(0xFF059669)),
    ];

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          isWide ? 32 : 16,
          isWide ? 28 : 16,
          isWide ? 32 : 16,
          isWide ? 32 : 104,
        ),
        children: [
          // Top Editorial Greeting Row
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.isUrdu ? 'خوش آمدید' : 'Good day,',
                      style: theme.textTheme.bodyMedium?.copyWith(color: muted),
                    ),
                    Text(
                      _customerName,
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.6,
                      ),
                    ),
                  ],
                ),
              ),
              if (!isWide)
                IconButton.filledTonal(
                  tooltip: 'Switch theme',
                  onPressed: widget.onToggleTheme,
                  icon: Icon(
                    isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                  ),
                ),
              const SizedBox(width: 8),
              ActionChip(
                avatar: const Icon(Icons.location_on_rounded, size: 16, color: Color(0xFF0A7E74)),
                label: Text(
                  _zoneLabel,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                onPressed: () {
                  setState(() {
                    if (_zoneId == 'johar-7') {
                      _zoneId = 'gulshan-13';
                      _zoneLabel = 'Gulshan-e-Iqbal 13D';
                    } else {
                      _zoneId = 'johar-7';
                      _zoneLabel = 'Gulistan-e-Johar Block 7';
                    }
                  });
                },
              ),
            ],
          ),
          const SizedBox(height: 22),

          // Split Bento Hero (fills wide desktop cleanly instead of skinny strip!)
          LayoutBuilder(
            builder: (ctx, c) {
              final twoCol = c.maxWidth >= 720;
              final heroCard = Container(
                padding: const EdgeInsets.all(26),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF0F172A), Color(0xFF0A5C56)],
                  ),
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x280F172A),
                      blurRadius: 30,
                      offset: Offset(0, 14),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.verified_rounded, size: 15, color: Color(0xFF5EEAD4)),
                          SizedBox(width: 6),
                          Text(
                            'Inspect first · Zero advance bid',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Home repairs without the guesswork.',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        height: 1.15,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.7,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'A verified Ustad visits, inspects the issue, agrees on a clear price with you, and issues a permanent cash receipt.',
                      style: TextStyle(
                        color: Color(0xFFE2E8F0),
                        fontSize: 14,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 22),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF5EEAD4),
                            foregroundColor: const Color(0xFF0F172A),
                            minimumSize: const Size(0, 50),
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                          ),
                          onPressed: () => _openRequest(),
                          icon: const Icon(Icons.add_rounded),
                          label: const Text(
                            'Book inspection',
                            style: TextStyle(fontWeight: FontWeight.w900),
                          ),
                        ),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: BorderSide(color: Colors.white.withValues(alpha: 0.35)),
                            minimumSize: const Size(0, 50),
                            padding: const EdgeInsets.symmetric(horizontal: 18),
                          ),
                          onPressed: () => setState(() => _tab = 2),
                          icon: const Icon(Icons.receipt_long_outlined, size: 18),
                          label: const Text('My receipts'),
                        ),
                      ],
                    ),
                  ],
                ),
              );

              final pulseCard = Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: const BoxDecoration(
                            color: Color(0xFF10B981),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${onlineWorkers.length} Ustads online now',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontFeatures: UstadTheme.tabular,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    _stepRow('1', 'Request visit', 'Text, voice or photo — no price needed'),
                    const SizedBox(height: 12),
                    _stepRow('2', 'Inspect & agree', 'Work starts only after you tap Agree'),
                    const SizedBox(height: 12),
                    _stepRow('3', 'Digital receipt', 'Permanent cash receipt saved forever'),
                  ],
                ),
              );

              if (twoCol) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 6, child: heroCard),
                    const SizedBox(width: 16),
                    Expanded(flex: 4, child: pulseCard),
                  ],
                );
              }
              return Column(
                children: [
                  heroCard,
                  const SizedBox(height: 14),
                  pulseCard,
                ],
              );
            },
          ),
          const SizedBox(height: 26),

          // Category Bento Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Choose a specialty',
                style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
              ),
              if (_selectedTrade != null)
                TextButton(
                  onPressed: () => setState(() => _selectedTrade = null),
                  child: const Text('Clear filter'),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: trades.map((t) {
              final selected = _selectedTrade == t.$1;
              final count = onlineWorkers.where((w) => w.trade == t.$1).length;
              return InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => setState(() => _selectedTrade = selected ? null : t.$1),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: isWide ? 172 : (MediaQuery.sizeOf(context).width - 44) / 2,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: selected ? t.$4 : surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: selected ? t.$4 : border),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: selected
                              ? Colors.white.withValues(alpha: 0.22)
                              : t.$4.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(t.$2, color: selected ? Colors.white : t.$4, size: 21),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t.$3,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: selected ? Colors.white : theme.colorScheme.onSurface,
                              ),
                            ),
                            Text(
                              '$count online',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontFeatures: UstadTheme.tabular,
                                color: selected ? Colors.white70 : muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 28),

          // Verified Pros Grid
          Text(
            'Verified Ustads near you',
            style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 12),
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (filteredWorkers.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: border),
              ),
              child: Row(
                children: [
                  const Icon(Icons.radar_rounded, color: Color(0xFF0A7E74), size: 32),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Text(
                      'No pros online for this filter right now. Post a request anyway and nearby technicians will be alerted.',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: const Color(0xFF0A7E74)),
                    onPressed: () => _openRequest(trade: _selectedTrade),
                    child: const Text('Post request'),
                  ),
                ],
              ),
            )
          else
            Wrap(
              spacing: 14,
              runSpacing: 14,
              children: filteredWorkers.map((w) {
                return Container(
                  width: isWide ? 320 : double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 24,
                            backgroundColor: const Color(0xFF0A7E74).withValues(alpha: 0.14),
                            child: Text(
                              w.fullName.isNotEmpty ? w.fullName[0].toUpperCase() : 'U',
                              style: const TextStyle(
                                color: Color(0xFF0A7E74),
                                fontWeight: FontWeight.w900,
                                fontSize: 18,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        w.fullName,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w900,
                                          fontSize: 16,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    const Icon(Icons.verified_rounded,
                                        size: 16, color: Color(0xFF0A7E74)),
                                  ],
                                ),
                                Text(
                                  '${w.trade.labelEn} · ${w.distanceKm.toStringAsFixed(1)} km',
                                  style: TextStyle(color: muted, fontSize: 12.5),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF59E0B).withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '★ ${w.rating.toStringAsFixed(1)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 12,
                                color: Color(0xFFD97706),
                                fontFeatures: UstadTheme.tabular,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF0A7E74),
                            foregroundColor: Colors.white,
                            minimumSize: const Size.fromHeight(48),
                          ),
                          onPressed: () => _openRequest(
                            trade: w.trade,
                            directWorkerId: w.id,
                          ),
                          child: const Text('Request visit (No advance price)'),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  Widget _stepRow(String num, String title, String sub) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: const Color(0xFF0A7E74).withValues(alpha: isDark ? 0.25 : 0.12),
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Text(
            num,
            style: const TextStyle(
              color: Color(0xFF0A7E74),
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
              Text(
                sub,
                style: TextStyle(
                  fontSize: 12,
                  color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildVisitsView(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final surface = isDark ? const Color(0xFF131A26) : Colors.white;
    final border = isDark ? const Color(0xFF232D3F) : const Color(0xFFE5E9F0);
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('My visits')),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: _myJobs.isEmpty
            ? ListView(
                padding: const EdgeInsets.all(24),
                children: const [
                  SizedBox(height: 60),
                  Center(child: Text('No service visits yet. Book your first inspection!')),
                ],
              )
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 104),
                itemCount: _myJobs.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (ctx, i) {
                  final j = _myJobs[i];
                  return InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () {
                      if (j.assignedWorkerId != null && j.assignedWorkerId!.isNotEmpty) {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => ActiveJobScreen(
                              jobId: j.id,
                              workerId: j.assignedWorkerId!,
                              agreedPkr: j.offerPricePkr ?? 0,
                              startPin: j.startPin ?? '',
                            ),
                          ),
                        );
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: border),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  j.titleEn,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${j.trade.labelEn} · Status: ${j.status}',
                                  style: const TextStyle(fontSize: 12.5),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right_rounded),
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }

  Widget _buildAccountView(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('Account')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 104),
        children: [
          SwitchListTile(
            title: const Text('Dark mode', style: TextStyle(fontWeight: FontWeight.w700)),
            value: isDark,
            onChanged: (_) => widget.onToggleTheme(),
          ),
          SwitchListTile(
            title: const Text('Urdu interface (اردو)', style: TextStyle(fontWeight: FontWeight.w700)),
            value: widget.isUrdu,
            onChanged: (_) => widget.onToggleLanguage(),
          ),
          const Divider(height: 24),
          ListTile(
            leading: const Icon(Icons.logout_rounded, color: UstadTheme.crimson),
            title: const Text(
              'Sign out',
              style: TextStyle(color: UstadTheme.crimson, fontWeight: FontWeight.w800),
            ),
            onTap: () async {
              await CustomerSupabaseService.instance.signOut();
              widget.onSignedOut();
            },
          ),
        ],
      ),
    );
  }
}

class _V3CustomerSidebar extends StatelessWidget {
  final int selectedIndex;
  final bool isDark;
  final bool isUrdu;
  final ValueChanged<int> onSelect;
  final VoidCallback onToggleTheme;
  final VoidCallback onToggleLanguage;
  final VoidCallback onNewRequest;

  const _V3CustomerSidebar({
    required this.selectedIndex,
    required this.isDark,
    required this.isUrdu,
    required this.onSelect,
    required this.onToggleTheme,
    required this.onToggleLanguage,
    required this.onNewRequest,
  });

  @override
  Widget build(BuildContext context) {
    final bg = isDark ? const Color(0xFF0F1623) : Colors.white;
    final border = isDark ? const Color(0xFF232D3F) : const Color(0xFFE5E9F0);
    final items = const [
      (Icons.explore_rounded, 'Discover'),
      (Icons.work_history_rounded, 'My visits'),
      (Icons.receipt_long_rounded, 'Receipts'),
      (Icons.person_rounded, 'Account'),
    ];
    return Container(
      width: 248,
      decoration: BoxDecoration(
        color: bg,
        border: Border(right: BorderSide(color: border)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: const Color(0xFF0A7E74),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.handyman_rounded, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 10),
              const Text(
                'UstadPlace',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, letterSpacing: -0.4),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF0F172A),
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(46),
              ),
              onPressed: onNewRequest,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('New request'),
            ),
          ),
          const SizedBox(height: 20),
          for (var i = 0; i < items.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: ListTile(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                selected: selectedIndex == i,
                selectedTileColor: const Color(0xFF0A7E74).withValues(alpha: 0.12),
                selectedColor: const Color(0xFF0A7E74),
                leading: Icon(items[i].$1),
                title: Text(items[i].$2, style: const TextStyle(fontWeight: FontWeight.w700)),
                onTap: () => onSelect(i),
              ),
            ),
          const Spacer(),
          Row(
            children: [
              IconButton.filledTonal(
                tooltip: 'Toggle theme',
                onPressed: onToggleTheme,
                icon: Icon(isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
              ),
              const SizedBox(width: 8),
              ActionChip(
                label: Text(isUrdu ? 'EN' : 'اردو'),
                onPressed: onToggleLanguage,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FloatingCapsuleDock extends StatelessWidget {
  final int selectedIndex;
  final bool isDark;
  final List<(IconData, IconData, String)> items;
  final ValueChanged<int> onSelect;

  const _FloatingCapsuleDock({
    required this.selectedIndex,
    required this.isDark,
    required this.items,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF131A26) : const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(999),
        boxShadow: const [
          BoxShadow(
            color: Color(0x380F172A),
            blurRadius: 24,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: List.generate(items.length, (i) {
          final active = selectedIndex == i;
          return Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(999),
              onTap: () => onSelect(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: active ? const Color(0xFF0A7E74) : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      active ? items[i].$2 : items[i].$1,
                      size: 20,
                      color: active ? Colors.white : const Color(0xFF94A3B8),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      items[i].$3,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: active ? Colors.white : const Color(0xFF94A3B8),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
