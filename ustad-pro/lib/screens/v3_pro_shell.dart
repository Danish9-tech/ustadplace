import 'package:flutter/material.dart';
import '../models/pro_models.dart';
import '../services/pro_prd_service.dart';
import '../services/pro_supabase_service.dart';
import '../theme/pro_theme.dart';
import 'pro_active_job_screen.dart';
import 'pro_insights_screen.dart';
import 'pro_safety_screen.dart';
import 'pro_schedule_screen.dart';

/// BRAND-NEW V3 Ustad Pro Dispatch Workspace.
/// Completely replaces the old ProShellScreen look with a Meta/Uber-grade
/// 2-column desktop Bento command center + mobile floating capsule dock.
/// 100% PRD v1.1 pure: Accept / Decline (NO advance price!).
class V3ProShell extends StatefulWidget {
  final bool isUrdu;
  final bool isDark;
  final VoidCallback onToggleLanguage;
  final VoidCallback onToggleDark;
  final VoidCallback onSignedOut;

  const V3ProShell({
    super.key,
    required this.isUrdu,
    required this.isDark,
    required this.onToggleLanguage,
    required this.onToggleDark,
    required this.onSignedOut,
  });

  @override
  State<V3ProShell> createState() => _V3ProShellState();
}

class _V3ProShellState extends State<V3ProShell> {
  int _tab = 0; // 0 Radar | 1 Active | 2 Tools | 3 Me
  String _filter = 'all'; // all | direct | voice | photo
  ProWorkerProfile? _worker;
  ProJobItem? _activeJob;
  final Set<String> _responded = <String>{};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final w = await ProSupabaseService.instance.fetchMyWorkerProfile();
    final active = await ProSupabaseService.instance.fetchMyActiveJob();
    if (!mounted) return;
    setState(() {
      _worker = w;
      _activeJob = active;
      _loading = false;
    });
  }

  Future<void> _toggleDuty() async {
    final w = _worker;
    if (w == null) return;
    await ProSupabaseService.instance.setOnlineStatus(!w.isOnline);
    await _load();
  }

  Future<void> _respond(ProJobItem job, bool accept) async {
    final res = await ProPrdService.instance.respondToRequest(
      jobId: job.id,
      accept: accept,
    );
    if (!mounted) return;
    if (!res.ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.error ?? 'Could not respond.')),
      );
      return;
    }
    setState(() => _responded.add(job.id));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          accept
              ? 'Accepted (no price required) · قبول کر لیا گیا'
              : 'Declined · رد کر دیا گیا',
        ),
      ),
    );
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 960;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvas = isDark ? const Color(0xFF0B0F17) : const Color(0xFFF6F8FB);

    final body = _loading
        ? const Center(child: CircularProgressIndicator())
        : _worker == null
            ? Center(
                child: FilledButton(
                  onPressed: _load,
                  child: const Text('Reload profile'),
                ),
              )
            : IndexedStack(
                index: _tab,
                children: [
                  _buildDispatchBoard(context, _worker!, isWide: isWide),
                  ProActiveJobScreen(
                    job: _activeJob,
                    isUrdu: widget.isUrdu,
                    onJobChanged: _load,
                  ),
                  _buildToolsHub(context, _worker!),
                  _buildMeView(context, _worker!),
                ],
              );

    if (isWide) {
      return Scaffold(
        backgroundColor: canvas,
        body: Row(
          children: [
            _V3ProSidebar(
              selectedIndex: _tab,
              isDark: isDark,
              isUrdu: widget.isUrdu,
              isOnline: _worker?.isOnline ?? false,
              onSelect: (i) => setState(() => _tab = i),
              onToggleDuty: _toggleDuty,
              onToggleTheme: widget.onToggleDark,
              onToggleLanguage: widget.onToggleLanguage,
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
              child: Container(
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
                  children: [
                    for (final entry in const [
                      (0, Icons.bolt_rounded, 'Dispatch'),
                      (1, Icons.engineering_rounded, 'Active'),
                      (2, Icons.grid_view_rounded, 'Tools'),
                      (3, Icons.person_rounded, 'Me'),
                    ])
                      Expanded(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: () => setState(() => _tab = entry.$1),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              color: _tab == entry.$1
                                  ? const Color(0xFF0A7E74)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  entry.$2,
                                  size: 20,
                                  color: _tab == entry.$1
                                      ? Colors.white
                                      : const Color(0xFF94A3B8),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  entry.$3,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: _tab == entry.$1
                                        ? Colors.white
                                        : const Color(0xFF94A3B8),
                                  ),
                                ),
                              ],
                            ),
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
    );
  }

  Widget _buildDispatchBoard(
    BuildContext context,
    ProWorkerProfile w, {
    required bool isWide,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final surface = isDark ? const Color(0xFF131A26) : Colors.white;
    final border = isDark ? const Color(0xFF232D3F) : const Color(0xFFE5E9F0);
    final muted = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    final controlPanel = Column(
      children: [
        // Hero Duty Control Card
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: w.isOnline
                  ? const [Color(0xFF0F172A), Color(0xFF0A5C56)]
                  : const [Color(0xFF1E293B), Color(0xFF334155)],
            ),
            borderRadius: BorderRadius.circular(26),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: w.isOnline
                          ? const Color(0xFF5EEAD4)
                          : const Color(0xFF94A3B8),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    w.isOnline ? 'ONLINE · Dispatch active' : 'OFFLINE · Paused',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                  const Spacer(),
                  Switch(
                    value: w.isOnline,
                    activeThumbColor: const Color(0xFF5EEAD4),
                    onChanged: (_) => _toggleDuty(),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                w.fullName,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${w.trade.labelEn} · ★ ${w.rating.toStringAsFixed(1)} · ${w.completedJobs} completed',
                style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 13),
              ),
              const SizedBox(height: 16),
              const LinearProgressIndicator(
                value: 0.25,
                minHeight: 7,
                backgroundColor: Color(0xFF334155),
                valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF5EEAD4)),
              ),
              const SizedBox(height: 6),
              const Text(
                'Daily goal: PKR 5,000 target',
                style: TextStyle(color: Color(0xFF5EEAD4), fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        // Quick Launchers Row
        Row(
          children: [
            _MiniAction(
              icon: Icons.insights_rounded,
              label: 'Insights',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => ProInsightsScreen(worker: w, isUrdu: widget.isUrdu)),
              ),
            ),
            const SizedBox(width: 10),
            _MiniAction(
              icon: Icons.schedule_rounded,
              label: 'Schedule',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => ProScheduleScreen(isUrdu: widget.isUrdu)),
              ),
            ),
            const SizedBox(width: 10),
            _MiniAction(
              icon: Icons.shield_outlined,
              label: 'Safety',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => ProSafetyScreen(isUrdu: widget.isUrdu)),
              ),
            ),
          ],
        ),
      ],
    );

    final feedPanel = StreamBuilder<List<ProJobItem>>(
      stream: ProSupabaseService.instance.watchOpenJobs(tradeFilter: w.trade),
      builder: (context, snap) {
        final all = snap.data ?? [];
        final filtered = all.where((j) {
          if (_filter == 'direct') return j.directWorkerId == w.id;
          if (_filter == 'voice') return (j.voiceNoteUrl ?? '').isNotEmpty;
          if (_filter == 'photo') return j.photoUrls.isNotEmpty;
          return true;
        }).toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'Live requests',
                  style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
                ),
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0A7E74).withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${filtered.length}',
                    style: const TextStyle(
                      color: Color(0xFF0A7E74),
                      fontWeight: FontWeight.w900,
                      fontFeatures: ProTheme.tabular,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final f in const [
                  ('all', 'All'),
                  ('direct', 'Direct'),
                  ('voice', 'Voice'),
                  ('photo', 'Photos'),
                ])
                  ChoiceChip(
                    label: Text(f.$2, style: const TextStyle(fontWeight: FontWeight.w700)),
                    selected: _filter == f.$1,
                    selectedColor: const Color(0xFF0A7E74),
                    labelStyle: TextStyle(
                      color: _filter == f.$1 ? Colors.white : theme.colorScheme.onSurface,
                    ),
                    onSelected: (_) => setState(() => _filter = f.$1),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            if (filtered.isEmpty)
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: border),
                ),
                child: const Text('No matching requests right now. Stay online to receive alerts.'),
              )
            else
              ...filtered.map(
                (j) => Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: j.directWorkerId == w.id
                          ? const Color(0xFFF59E0B)
                          : border,
                      width: j.directWorkerId == w.id ? 1.5 : 1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: j.directWorkerId == w.id
                                  ? const Color(0xFFF59E0B).withValues(alpha: 0.16)
                                  : const Color(0xFF0A7E74).withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              j.directWorkerId == w.id ? 'DIRECT REQUEST' : 'INSPECT FIRST',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                                color: j.directWorkerId == w.id
                                    ? const Color(0xFFD97706)
                                    : const Color(0xFF0A7E74),
                              ),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '${j.distanceKm.toStringAsFixed(1)} km',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: muted,
                              fontFeatures: ProTheme.tabular,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        widget.isUrdu ? j.titleUr : j.titleEn,
                        style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${j.customerName} · ${j.addressNote ?? j.neighborhoodId}',
                        style: TextStyle(fontSize: 13, color: muted),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          OutlinedButton(
                            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
                            onPressed: _responded.contains(j.id) ? null : () => _respond(j, false),
                            child: Text(widget.isUrdu ? 'رد' : 'Decline'),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFF0A7E74),
                                foregroundColor: Colors.white,
                                minimumSize: const Size.fromHeight(48),
                              ),
                              onPressed: _responded.contains(j.id) ? null : () => _respond(j, true),
                              child: Text(
                                _responded.contains(j.id)
                                    ? 'Response sent'
                                    : (widget.isUrdu
                                        ? 'قبول کریں (کوئی قیمت نہیں)'
                                        : 'Accept (No advance price)'),
                                style: const TextStyle(fontWeight: FontWeight.w900),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          isWide ? 32 : 16,
          isWide ? 28 : 16,
          isWide ? 32 : 16,
          isWide ? 32 : 104,
        ),
        children: [
          if (isWide)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 4, child: controlPanel),
                const SizedBox(width: 24),
                Expanded(flex: 6, child: feedPanel),
              ],
            )
          else ...[
            controlPanel,
            const SizedBox(height: 22),
            feedPanel,
          ],
        ],
      ),
    );
  }

  Widget _buildToolsHub(BuildContext context, ProWorkerProfile w) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('Workspace tools')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 104),
        children: [
          ListTile(
            leading: const Icon(Icons.insights_rounded, color: Color(0xFF0A7E74)),
            title: const Text('Performance insights', style: TextStyle(fontWeight: FontWeight.w800)),
            subtitle: const Text('Level ring, rating & tips'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => ProInsightsScreen(worker: w, isUrdu: widget.isUrdu)),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.schedule_rounded, color: Color(0xFF0A7E74)),
            title: const Text('Availability & break mode', style: TextStyle(fontWeight: FontWeight.w800)),
            subtitle: const Text('Working days & pause toggle'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => ProScheduleScreen(isUrdu: widget.isUrdu)),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.shield_outlined, color: Color(0xFF059669)),
            title: const Text('Safety center', style: TextStyle(fontWeight: FontWeight.w800)),
            subtitle: const Text('SOS alert, 15 & 1122 dialer'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => ProSafetyScreen(isUrdu: widget.isUrdu)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMeView(BuildContext context, ProWorkerProfile w) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: Text(w.fullName)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 104),
        children: [
          SwitchListTile(
            title: const Text('Dark mode', style: TextStyle(fontWeight: FontWeight.w700)),
            value: isDark,
            onChanged: (_) => widget.onToggleDark(),
          ),
          SwitchListTile(
            title: const Text('Urdu interface (اردو)', style: TextStyle(fontWeight: FontWeight.w700)),
            value: widget.isUrdu,
            onChanged: (_) => widget.onToggleLanguage(),
          ),
          const Divider(height: 24),
          ListTile(
            leading: const Icon(Icons.logout_rounded, color: ProTheme.crimson),
            title: const Text('Sign out', style: TextStyle(color: ProTheme.crimson, fontWeight: FontWeight.w800)),
            onTap: () async {
              await ProSupabaseService.instance.signOut();
              widget.onSignedOut();
            },
          ),
        ],
      ),
    );
  }
}

class _MiniAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _MiniAction({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF131A26) : Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isDark ? const Color(0xFF232D3F) : const Color(0xFFE5E9F0),
            ),
          ),
          child: Column(
            children: [
              Icon(icon, color: const Color(0xFF0A7E74)),
              const SizedBox(height: 6),
              Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
            ],
          ),
        ),
      ),
    );
  }
}

class _V3ProSidebar extends StatelessWidget {
  final int selectedIndex;
  final bool isDark;
  final bool isUrdu;
  final bool isOnline;
  final ValueChanged<int> onSelect;
  final VoidCallback onToggleDuty;
  final VoidCallback onToggleTheme;
  final VoidCallback onToggleLanguage;

  const _V3ProSidebar({
    required this.selectedIndex,
    required this.isDark,
    required this.isUrdu,
    required this.isOnline,
    required this.onSelect,
    required this.onToggleDuty,
    required this.onToggleTheme,
    required this.onToggleLanguage,
  });

  @override
  Widget build(BuildContext context) {
    final bg = isDark ? const Color(0xFF0F1623) : Colors.white;
    final border = isDark ? const Color(0xFF232D3F) : const Color(0xFFE5E9F0);
    const items = [
      (Icons.bolt_rounded, 'Dispatch'),
      (Icons.engineering_rounded, 'Active job'),
      (Icons.grid_view_rounded, 'Tools'),
      (Icons.person_rounded, 'Profile'),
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
                  color: const Color(0xFF0F172A),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.bolt_rounded, color: Color(0xFF5EEAD4), size: 22),
              ),
              const SizedBox(width: 10),
              const Text(
                'Ustad Pro',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: isOnline ? const Color(0xFF0A7E74) : const Color(0xFF475569),
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(46),
              ),
              onPressed: onToggleDuty,
              child: Text(isOnline ? '● Online' : '○ Go Online'),
            ),
          ),
          const SizedBox(height: 18),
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
