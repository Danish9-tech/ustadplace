import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config/app_config.dart';
import '../models/marketplace_models.dart';
import '../services/supabase_service.dart';
import '../theme/ustad_theme.dart';
import 'astryx_customer_hub.dart';
import 'receipt_history_screen.dart';
import 'active_job_screen.dart';
import 'live_bidding_screen.dart';
import 'post_job_screen.dart';

class RadarHomeScreen extends StatefulWidget {
  final bool isUrdu;
  final bool isDark;
  final VoidCallback onToggleLanguage;
  final VoidCallback onToggleTheme;
  final VoidCallback? onSignedOut;

  const RadarHomeScreen({
    super.key,
    required this.isUrdu,
    required this.isDark,
    required this.onToggleLanguage,
    required this.onToggleTheme,
    this.onSignedOut,
  });

  @override
  State<RadarHomeScreen> createState() => _RadarHomeScreenState();
}

class _RadarHomeScreenState extends State<RadarHomeScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final MapController _mapController = MapController();
  TradeCategory? _selectedTrade;
  List<WorkerProfile> _workers = [];
  List<NeighborhoodZone> _zones = [];
  List<JobRequest> _myJobs = [];
  CustomerProfileInfo? _customerProfile;
  String _selectedZoneId = AppConfig.defaultZoneId;
  double _centerLat = AppConfig.defaultRadarLat;
  double _centerLng = AppConfig.defaultRadarLng;
  bool _loading = true;
  bool _gpsLoading = false;
  bool _gpsLocked = false;
  bool _showMapExpanded = false;
  int _navIndex = 0;

  bool get _isFlutterTest => WidgetsBinding.instance.runtimeType
      .toString()
      .contains('TestWidgetsFlutterBinding');

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        CustomerSupabaseService.instance.fetchZones(),
        CustomerSupabaseService.instance.fetchVerifiedWorkers(),
        CustomerSupabaseService.instance.fetchMyJobs(),
        CustomerSupabaseService.instance.fetchMyCustomerProfile(),
      ]);
      final fetchedZones = results[0] as List<NeighborhoodZone>;
      final fetchedWorkers = results[1] as List<WorkerProfile>;
      final fetchedJobs = results[2] as List<JobRequest>;
      final profile = results[3] as CustomerProfileInfo?;
      if (!mounted) return;
      setState(() {
        _zones = fetchedZones;
        _workers = fetchedWorkers;
        _myJobs = fetchedJobs;
        _customerProfile = profile;
        if (_zones.isNotEmpty && !_zones.any((z) => z.id == _selectedZoneId)) {
          _selectedZoneId = _zones.first.id;
          _centerLat = _zones.first.lat;
          _centerLng = _zones.first.lng;
        }
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _lockLiveGps() async {
    if (_gpsLoading) return;
    setState(() => _gpsLoading = true);
    try {
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.deniedForever ||
          perm == LocationPermission.denied) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Enable location permission to detect your area.'),
            ),
          );
        }
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      ).timeout(const Duration(seconds: 8));
      if (!mounted) return;
      setState(() {
        _centerLat = pos.latitude;
        _centerLng = pos.longitude;
        _gpsLocked = true;
      });
      if (_showMapExpanded && !_isFlutterTest) {
        _mapController.move(LatLng(_centerLat, _centerLng), 14.5);
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Live GPS location updated.')),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not fetch GPS right now. Tap to retry.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _gpsLoading = false);
    }
  }

  List<WorkerProfile> get _visibleWorkers {
    final filtered = _workers.where((w) {
      if (!w.isOnline || w.isBusy) return false;
      if (_selectedTrade != null && w.trade != _selectedTrade) return false;
      return true;
    }).toList();
    filtered.sort((a, b) {
      final da = haversineKm(_centerLat, _centerLng, a.lat, a.lng);
      final db = haversineKm(_centerLat, _centerLng, b.lat, b.lng);
      return da.compareTo(db);
    });
    return filtered;
  }

  String _locationLabel() {
    if (_gpsLocked) {
      return widget.isUrdu
          ? 'لائیو GPS مقام'
          : 'Gulistan-e-Johar, Karachi';
    }
    final z = _zones.where((e) => e.id == _selectedZoneId).toList();
    if (z.isNotEmpty) {
      return widget.isUrdu ? z.first.nameUr : z.first.nameEn;
    }
    return widget.isUrdu ? 'گلستانِ جوہر، کراچی' : 'Gulistan-e-Johar, Karachi';
  }

  String _initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .take(2)
        .toList();
    if (parts.isEmpty) return 'UP';
    return parts.map((p) => p[0].toUpperCase()).join();
  }

  IconData _tradeIcon(TradeCategory t) {
    switch (t) {
      case TradeCategory.plumber:
        return Icons.plumbing_rounded;
      case TradeCategory.electrician:
        return Icons.electrical_services_rounded;
      case TradeCategory.acTech:
        return Icons.ac_unit_rounded;
      case TradeCategory.carpenter:
        return Icons.carpenter_rounded;
      case TradeCategory.sanitary:
        return Icons.water_drop_outlined;
      case TradeCategory.painter:
        return Icons.format_paint_rounded;
    }
  }

  void _openCompose({
    TradeCategory? trade,
    bool autoVoice = false,
    String? directWorkerId,
  }) {
    if (_customerProfile?.isBlocked == true) {
      showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Account Restricted'),
          content: Text(
            _customerProfile?.blockedReason?.isNotEmpty == true
                ? 'Blocked: ${_customerProfile!.blockedReason}'
                : 'Your customer account is restricted. Contact UstadPlace support.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Close'),
            ),
            FilledButton(
              onPressed: () => launchUrl(
                Uri.parse('https://wa.me/923000000000'),
                mode: LaunchMode.externalApplication,
              ),
              child: const Text('WhatsApp Support'),
            ),
          ],
        ),
      );
      return;
    }
    Navigator.of(context)
        .push(
          MaterialPageRoute(
            builder: (_) => PostJobScreen(
              initialTrade: trade ?? _selectedTrade ?? TradeCategory.plumber,
              directWorkerId: directWorkerId,
              zoneId: _selectedZoneId,
              lat: _centerLat,
              lng: _centerLng,
              autoStartVoice: autoVoice,
            ),
          ),
        )
        .then((_) => _loadData());
  }

  void _openZonePicker() {
    if (_zones.isEmpty) {
      _lockLiveGps();
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Select Service Area',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      _lockLiveGps();
                    },
                    icon: const Icon(Icons.my_location_rounded, size: 16),
                    label: const Text('Use GPS'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: _zones.length,
                  itemBuilder: (ctx, i) {
                    final z = _zones[i];
                    final selected = !_gpsLocked && z.id == _selectedZoneId;
                    return ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      leading: Icon(
                        Icons.location_on_outlined,
                        color: selected
                            ? Theme.of(context).colorScheme.primary
                            : Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                      title: Text(
                        widget.isUrdu ? z.nameUr : z.nameEn,
                        style: TextStyle(
                          fontWeight:
                              selected ? FontWeight.w800 : FontWeight.w600,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      trailing: selected
                          ? Icon(Icons.check_rounded,
                              color: Theme.of(context).colorScheme.primary)
                          : null,
                      onTap: () {
                        setState(() {
                          _selectedZoneId = z.id;
                          _centerLat = z.lat;
                          _centerLng = z.lng;
                          _gpsLocked = false;
                        });
                        Navigator.of(ctx).pop();
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openEditProfileSheet() {
    final nameCtrl = TextEditingController(
      text: _customerProfile?.fullName ??
          CustomerSupabaseService.instance.currentUserName,
    );
    final phoneCtrl = TextEditingController(
      text: (_customerProfile?.phone ?? '').startsWith('user-') ? '' : (_customerProfile?.phone ?? ''),
    );
    final addressCtrl = TextEditingController(
      text: _customerProfile?.homeAddress ?? '',
    );
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'My Profile & Saved Addresses',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Full Name'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: phoneCtrl,
              enabled: false,
              decoration: const InputDecoration(labelText: 'Mobile Number', helperText: 'Linked to your account'),
            ),
            const SizedBox(height: 10),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.home_outlined,
                  color: Theme.of(context).colorScheme.primary),
              title: Text(_locationLabel(),
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Theme.of(context).colorScheme.onSurface,
                  )),
              subtitle: Text('Default service location',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  )),
              trailing: TextButton(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  _openZonePicker();
                },
                child: const Text('Change'),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: addressCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Home Address (Flat, House, Street, Landmark)',
                hintText: 'e.g. Flat A-311, Shumail Complex, Mosmiyat',
              ),
            ),
            const SizedBox(height: 14),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.primary,
              ),
              onPressed: () async {
                FocusScope.of(ctx).unfocus();
                final trimmed = nameCtrl.text.trim();
                final trimmedAddress = addressCtrl.text.trim();
                final currentName = _customerProfile?.fullName ??
                    CustomerSupabaseService.instance.currentUserName;
                final currentAddress = _customerProfile?.homeAddress ?? '';
                if (trimmed.isNotEmpty &&
                    (trimmed != currentName ||
                        trimmedAddress != currentAddress)) {
                  final ok = await CustomerSupabaseService.instance
                      .updateMyCustomerProfile(
                    fullName: trimmed,
                    homeAddress: trimmedAddress,
                  );
                  if (ok && mounted) {
                    setState(() {
                      final prev = _customerProfile;
                      _customerProfile = CustomerProfileInfo(
                        id: prev?.id ??
                            (CustomerSupabaseService.instance.currentUserId ?? 'local'),
                        fullName: trimmed,
                        phone: prev?.phone ?? '',
                        homeAddress: trimmedAddress,
                        isBlocked: prev?.isBlocked ?? false,
                        blockedReason: prev?.blockedReason,
                      );
                    });
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Profile & home address saved.'),
                      ),
                    );
                  }
                }
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
              child: const Text('Save & Done'),
            ),
          ],
        ),
      ),
    );
  }

  void _openMyJobsDialog() {
    final activeJobs = _myJobs.where((j) => j.status != 'cancelled').toList();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 520),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'My Repairs & Visits (${activeJobs.length})',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (activeJobs.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 28),
                    child: Text(
                      'You have not posted any repair requests yet.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  )
                else
                  Flexible(
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: activeJobs.length,
                      itemBuilder: (ctx, i) {
                        final job = activeJobs[i];
                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          decoration: BoxDecoration(
                            color: Theme.of(context).cardColor,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: Theme.of(context).dividerColor,
                            ),
                          ),
                          child: ListTile(
                            onTap: () {
                              Navigator.of(ctx).pop();
                              if (job.status == 'open') {
                                Navigator.of(context)
                                    .push(
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            LiveBiddingScreen(job: job),
                                      ),
                                    )
                                    .then((result) {
                                  if (result == true && mounted) {
                                    setState(() {
                                      _myJobs = _myJobs
                                          .where((item) => item.id != job.id)
                                          .toList();
                                    });
                                  }
                                  _loadData();
                                });
                              } else if (job.assignedWorkerId != null) {
                                Navigator.of(context)
                                    .push(
                                      MaterialPageRoute(
                                        builder: (_) => ActiveJobScreen(
                                          jobId: job.id,
                                          workerId: job.assignedWorkerId!,
                                          agreedPkr: job.offerPricePkr ?? 1000,
                                          startPin: job.startPin ?? '----',
                                        ),
                                      ),
                                    )
                                    .then((_) => _loadData());
                              }
                            },
                            leading: CircleAvatar(
                              backgroundColor: Theme.of(context)
                                  .colorScheme
                                  .primary
                                  .withValues(alpha: 0.12),
                              child: Icon(
                                _tradeIcon(job.trade),
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                            title: Text(
                              job.titleEn,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                            subtitle: Text(
                              '${job.trade.labelEn} · ${job.status.toUpperCase()} · ${formatPkr(job.offerPricePkr)}',
                              style: TextStyle(
                                fontSize: 12,
                                fontFeatures: UstadTheme.tabular,
                                color: Theme.of(context).colorScheme.onSurfaceVariant,
                              ),
                            ),
                            trailing: const Icon(Icons.chevron_right_rounded),
                          ),
                        );
                      },
                    ),
                  ),
                const SizedBox(height: 12),
                const Divider(height: 1),
                const SizedBox(height: 10),
                Text(
                  'Quote History (read-only)',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 6),
                Flexible(
                  child: FutureBuilder<List<Map<String, dynamic>>>(
                    future: CustomerSupabaseService.instance.fetchQuoteHistory(),
                    builder: (ctx, snap) {
                      if (snap.connectionState == ConnectionState.waiting) {
                        return const Padding(
                          padding: EdgeInsets.all(12),
                          child: Center(
                            child: SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                        );
                      }
                      final rows = snap.data ?? const [];
                      if (rows.isEmpty) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            'No quote history yet.',
                            style: TextStyle(
                              fontSize: 12,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                          ),
                        );
                      }
                      return ListView.builder(
                        shrinkWrap: true,
                        itemCount: rows.length,
                        itemBuilder: (ctx, i) {
                          final q = rows[i];
                          final status = (q['status'] ?? '').toString();
                          final byRole =
                              (q['cancelled_by_role'] ?? '').toString();
                          final statusLabel = byRole.isNotEmpty &&
                                  (status == 'cancelled' ||
                                      status == 'withdrawn' ||
                                      status == 'deleted')
                              ? '${status.toUpperCase()} by $byRole'
                              : status.toUpperCase();
                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Theme.of(context)
                                  .colorScheme
                                  .surfaceContainerHighest
                                  .withValues(alpha: 0.5),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: Theme.of(context).dividerColor,
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${q['job_title'] ?? 'Repair'} · ${q['technician_name'] ?? 'Technician'}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurface,
                                        ),
                                      ),
                                      Text(
                                        'PKR ${q['total_pkr'] ?? 0} · $statusLabel',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ).whenComplete(() {
      if (mounted && _navIndex != 0) {
        setState(() => _navIndex = 0);
      }
    });
  }

  void _openSupportDialog() {
    final subjectCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          'Safety & Support',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: subjectCtrl,
              decoration: const InputDecoration(labelText: 'Subject'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: descCtrl,
              maxLines: 3,
              decoration:
                  const InputDecoration(labelText: 'How can we help you?'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: UstadTheme.brandTeal,
            ),
            onPressed: () async {
              final res =
                  await CustomerSupabaseService.instance.submitSupportTicket(
                category: 'support',
                subject: subjectCtrl.text.trim().isEmpty
                    ? 'Customer Support Request'
                    : subjectCtrl.text.trim(),
                description: descCtrl.text.trim(),
              );
              if (!ctx.mounted) return;
              Navigator.of(ctx).pop();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      res.ok
                          ? 'Support ticket sent to UstadPlace Ops.'
                          : (res.error ?? 'Could not submit ticket.'),
                    ),
                  ),
                );
              }
            },
            child: const Text('Submit'),
          ),
        ],
      ),
    );
  }

  Widget _buildEndDrawer() {
    final displayName = _customerProfile?.fullName ??
        CustomerSupabaseService.instance.currentUserName;
    final phone = _customerProfile?.phone ?? '';
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final drawerBg = isDark ? UstadTheme.brandInk : UstadTheme.surfaceCard;
    final headerBg = isDark ? const Color(0xFF020617) : UstadTheme.brandInk;
    final primaryText = isDark ? Colors.white : UstadTheme.brandInk;
    final secondaryText =
        isDark ? const Color(0xFFCBD5E1) : UstadTheme.slateMuted;
    final dividerColor =
        isDark ? const Color(0xFF334155) : UstadTheme.borderHairline;

    return Drawer(
      backgroundColor: drawerBg,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.fromLTRB(20, 18, 14, 20),
              color: headerBg,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: UstadTheme.brandTeal,
                    child: Text(
                      _initials(displayName),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 17,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (phone.isNotEmpty && !phone.startsWith('user-')) ...[
                          const SizedBox(height: 2),
                          Text(
                            phone,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                              fontFeatures: UstadTheme.tabular,
                            ),
                          ),
                        ],
                        const SizedBox(height: 6),
                        InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: () {
                            Navigator.of(context).pop();
                            _openEditProfileSheet();
                          },
                          child: Container(
                            constraints: const BoxConstraints(
                              minHeight: 48,
                              minWidth: 48,
                            ),
                            alignment: Alignment.centerLeft,
                            child: const Text(
                              'Edit profile →',
                              style: TextStyle(
                                color: Color(0xFF5EEAD4),
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white.withValues(alpha: 0.14),
                      foregroundColor: Colors.white,
                      minimumSize: const Size(36, 36),
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, size: 18),
                  ),
                ],
              ),
            ),

            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 12),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 6),
                    child: Text(
                      'ACCOUNT & BOOKINGS',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                        color: secondaryText,
                      ),
                    ),
                  ),
                  ListTile(
                    iconColor: primaryText,
                    textColor: primaryText,
                    leading: const Icon(Icons.person_outline_rounded),
                    title: const Text('My profile & addresses',
                        style: TextStyle(fontWeight: FontWeight.w600)),
                    onTap: () {
                      Navigator.of(context).pop();
                      _openEditProfileSheet();
                    },
                  ),
                  ListTile(
                    textColor: primaryText,
                    leading: const Icon(Icons.add_circle_outline_rounded,
                        color: UstadTheme.brandTeal),
                    title: const Text('Post a new repair',
                        style: TextStyle(fontWeight: FontWeight.w600)),
                    onTap: () {
                      Navigator.of(context).pop();
                      _openCompose();
                    },
                  ),
                  ListTile(
                    iconColor: primaryText,
                    textColor: primaryText,
                    leading: const Icon(Icons.history_rounded),
                    title: const Text('My repairs & visits',
                        style: TextStyle(fontWeight: FontWeight.w600)),
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: isDark
                            ? UstadTheme.brandTeal.withValues(alpha: 0.25)
                            : UstadTheme.brandTealSoft,
                        borderRadius:
                            BorderRadius.circular(UstadTheme.pillRadius),
                      ),
                      child: Text(
                        '${_myJobs.length}',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: isDark
                              ? const Color(0xFF5EEAD4)
                              : UstadTheme.brandTeal,
                          fontFeatures: UstadTheme.tabular,
                        ),
                      ),
                    ),
                    onTap: () {
                      Navigator.of(context).pop();
                      _openMyJobsDialog();
                    },
                  ),
                  ListTile(
                    iconColor: primaryText,
                    textColor: primaryText,
                    leading: const Icon(Icons.support_agent_rounded),
                    title: const Text('Safety & support',
                        style: TextStyle(fontWeight: FontWeight.w600)),
                    onTap: () {
                      Navigator.of(context).pop();
                      _openSupportDialog();
                    },
                  ),
                  Divider(height: 24, color: dividerColor),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
                    child: Text(
                      'PREFERENCES',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                        color: secondaryText,
                      ),
                    ),
                  ),
                  ListTile(
                    leading: const Icon(Icons.auto_awesome_mosaic_outlined,
                        color: UstadTheme.brandTeal),
                    title: Text('Astryx Hub (New UI)',
                        style: TextStyle(
                            fontWeight: FontWeight.w700, color: primaryText)),
                    subtitle: Text('Frame-first services & records view',
                        style: TextStyle(color: secondaryText)),
                    trailing: Icon(Icons.chevron_right_rounded,
                        color: secondaryText),
                    onTap: () {
                      Navigator.of(context).pop();
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => AstryxCustomerHub(
                            zoneId: 'johar-7',
                            lat: 24.9180,
                            lng: 67.1292,
                            isDark: widget.isDark,
                            onToggleTheme: widget.onToggleTheme,
                            isUrdu: widget.isUrdu,
                            onToggleLanguage: widget.onToggleLanguage,
                          ),
                        ),
                      );
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.receipt_long_outlined,
                        color: UstadTheme.brandTeal),
                    title: Text('Receipt history',
                        style: TextStyle(
                            fontWeight: FontWeight.w600, color: primaryText)),
                    subtitle: Text('Permanent digital cash receipts',
                        style: TextStyle(color: secondaryText)),
                    trailing: Icon(Icons.chevron_right_rounded,
                        color: secondaryText),
                    onTap: () {
                      Navigator.of(context).pop();
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const ReceiptHistoryScreen(),
                        ),
                      );
                    },
                  ),
                  SwitchListTile(
                    title: Text('Urdu interface',
                        style: TextStyle(
                            fontWeight: FontWeight.w600, color: primaryText)),
                    subtitle: Text('اردو زبان',
                        style: TextStyle(color: secondaryText)),
                    activeThumbColor: UstadTheme.brandTeal,
                    value: widget.isUrdu,
                    onChanged: (_) => widget.onToggleLanguage(),
                  ),
                  SwitchListTile(
                    title: Text('Dark mode',
                        style: TextStyle(
                            fontWeight: FontWeight.w600, color: primaryText)),
                    activeThumbColor: UstadTheme.brandTeal,
                    value: widget.isDark,
                    onChanged: (_) => widget.onToggleTheme(),
                  ),
                ],
              ),
            ),

            Divider(height: 1, color: dividerColor),
            ListTile(
              leading: const Icon(Icons.logout_rounded,
                  color: UstadTheme.crimson),
              title: const Text(
                'Sign out',
                style: TextStyle(
                  color: UstadTheme.crimson,
                  fontWeight: FontWeight.w700,
                ),
              ),
              onTap: () async {
                Navigator.of(context).pop();
                await CustomerSupabaseService.instance.signOut();
                widget.onSignedOut?.call();
              },
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
              child: Text(
                'UstadPlace · Karachi',
                style: TextStyle(
                  fontSize: 11.5,
                  color: secondaryText,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visibleWorkers;
    final totalOnline = _workers.where((w) => w.isOnline && !w.isBusy).length;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      endDrawer: _buildEndDrawer(),
      onEndDrawerChanged: (isOpen) {
        if (!isOpen && mounted && _navIndex != 0) {
          setState(() => _navIndex = 0);
        }
      },
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: RefreshIndicator(
              onRefresh: _loadData,
              child: CustomScrollView(
                slivers: [
                    // 1. Top Bar
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 12, 10),
                      child: Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.primary,
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: Icon(
                              Icons.handyman_rounded,
                              color: Theme.of(context).colorScheme.onPrimary,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'UstadPlace',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              color: Theme.of(context).colorScheme.onSurface,
                              letterSpacing: -0.4,
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            tooltip: 'Switch theme',
                            onPressed: widget.onToggleTheme,
                            icon: Icon(
                              widget.isDark
                                  ? Icons.light_mode_outlined
                                  : Icons.dark_mode_outlined,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                          IconButton(
                            tooltip: _showMapExpanded
                                ? 'Hide map'
                                : 'Toggle live map',
                            onPressed: () => setState(
                                () => _showMapExpanded = !_showMapExpanded),
                            icon: Icon(
                              _showMapExpanded
                                  ? Icons.map_rounded
                                  : Icons.map_outlined,
                              color: _showMapExpanded
                                  ? Theme.of(context).colorScheme.primary
                                  : Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Menu',
                            onPressed: () =>
                                _scaffoldKey.currentState?.openEndDrawer(),
                            icon: Icon(
                              Icons.menu_rounded,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // 2. Smart Location Bar + Solid Teal GPS Button
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                      child: Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              onTap: _openZonePicker,
                              borderRadius: BorderRadius.circular(16),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 11,
                                ),
                                decoration: BoxDecoration(
                                  color: Theme.of(context).cardColor,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: Theme.of(context).dividerColor,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.location_on_rounded,
                                      size: 19,
                                      color: Theme.of(context).colorScheme.primary,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Service location',
                                            style: TextStyle(
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w600,
                                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                                            ),
                                          ),
                                          Text(
                                            _locationLabel(),
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w800,
                                              color: Theme.of(context).colorScheme.onSurface,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Text(
                                      _gpsLocked
                                          ? 'GPS active'
                                          : 'Tap to adjust',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                        color: _gpsLocked
                                            ? UstadTheme.emeraldDark
                                            : Theme.of(context).colorScheme.primary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          SizedBox(
                            width: 48,
                            height: 48,
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: Theme.of(context).colorScheme.primary,
                                foregroundColor: Theme.of(context).colorScheme.onPrimary,
                                padding: EdgeInsets.zero,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              onPressed: _gpsLoading ? null : _lockLiveGps,
                              child: _gpsLoading
                                  ? SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Theme.of(context).colorScheme.onPrimary,
                                      ),
                                    )
                                  : Icon(
                                      Icons.my_location_rounded,
                                      size: 21,
                                      color: Theme.of(context).colorScheme.onPrimary,
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Optional Expandable Map Preview
                  if (_showMapExpanded && !_isFlutterTest)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: SizedBox(
                            height: 210,
                            child: FlutterMap(
                              mapController: _mapController,
                              options: MapOptions(
                                initialCenter: LatLng(_centerLat, _centerLng),
                                initialZoom: 13.8,
                              ),
                              children: [
                                TileLayer(
                                  urlTemplate:
                                      'https://mt1.google.com/vt/lyrs=m&x={x}&y={y}&z={z}',
                                  userAgentPackageName: AppConfig.bundleId,
                                ),
                                MarkerLayer(
                                  markers: [
                                    Marker(
                                      point: LatLng(_centerLat, _centerLng),
                                      width: 30,
                                      height: 30,
                                      child: Container(
                                        decoration: BoxDecoration(
                                          color: UstadTheme.brandTeal
                                              .withValues(alpha: 0.25),
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: UstadTheme.brandTeal,
                                            width: 3,
                                          ),
                                        ),
                                      ),
                                    ),
                                    ...visible.map(
                                      (w) => Marker(
                                        point: LatLng(w.lat, w.lng),
                                        width: 24,
                                        height: 24,
                                        child: Container(
                                          decoration: BoxDecoration(
                                            color: UstadTheme.emerald,
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: Colors.white,
                                              width: 2,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),

                  // 3. Hero Quick-Request Card (#0F172A)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
                      child: Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Theme.of(context).brightness == Brightness.dark
                              ? const Color(0xFF1E293B)
                              : UstadTheme.brandInk,
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'What needs fixing today?',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.5,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Inspect first. Agree on price after visit, then get a receipt.',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 10),
                            const Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                _HeroTrustChip(label: '1 · Request'),
                                _HeroTrustChip(label: '2 · Inspect & Agree'),
                                _HeroTrustChip(label: '3 · Receipt'),
                              ],
                            ),
                            const SizedBox(height: 14),
                            InkWell(
                              onTap: () => _openCompose(),
                              borderRadius: BorderRadius.circular(14),
                              child: Container(
                                padding: const EdgeInsets.fromLTRB(
                                    14, 8, 8, 8),
                                decoration: BoxDecoration(
                        color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF0F172A) : Colors.white,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.search_rounded,
                                      size: 20,
                            color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF94A3B8) : UstadTheme.slateMuted,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'What needs fixing?',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF94A3B8) : UstadTheme.slateMuted,
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                    Container(
                                      width: 38,
                                      height: 38,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF59E0B),
                                        borderRadius: BorderRadius.circular(11),
                                      ),
                                      child: const Icon(
                                        Icons.mic_rounded,
                                        color: UstadTheme.brandInk,
                                        size: 20,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: InkWell(
                                    onTap: () => _openCompose(autoVoice: true),
                                    borderRadius: BorderRadius.circular(999),
                                    child: Container(
                                      constraints:
                                          const BoxConstraints(minHeight: 48),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 10),
                                      decoration: BoxDecoration(
                                        color: Colors.white
                                            .withValues(alpha: 0.1),
                                        borderRadius:
                                            BorderRadius.circular(999),
                                      ),
                                      child: const Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Icon(Icons.graphic_eq_rounded,
                                              size: 16,
                                              color: Color(0xFF5EEAD4)),
                                          SizedBox(width: 6),
                                          Flexible(
                                            child: FittedBox(
                                              fit: BoxFit.scaleDown,
                                              child: Text(
                                              'Voice note اردو',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize: 12,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: InkWell(
                                    onTap: () => _openCompose(),
                                    borderRadius: BorderRadius.circular(999),
                                    child: Container(
                                      constraints:
                                          const BoxConstraints(minHeight: 48),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 10),
                                      decoration: BoxDecoration(
                                        color: Colors.white
                                            .withValues(alpha: 0.1),
                                        borderRadius:
                                            BorderRadius.circular(999),
                                      ),
                                      child: const Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Icon(Icons.add_a_photo_outlined,
                                              size: 15,
                                              color: Color(0xFF5EEAD4)),
                                          SizedBox(width: 6),
                                          Flexible(
                                            child: Text(
                                              'Add photos',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize: 12,
                                                fontWeight: FontWeight.w700,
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
                          ],
                        ),
                      ),
                    ),
                  ),

                  // 4. Compact 3x2 Service Grid Header
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              'Choose a service',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Theme.of(context).brightness == Brightness.dark
                                  ? const Color(0xFF064E3B)
                                  : UstadTheme.onlineSoftBg,
                              borderRadius:
                                  BorderRadius.circular(UstadTheme.pillRadius),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 7,
                                  height: 7,
                                  decoration: const BoxDecoration(
                                    color: UstadTheme.emerald,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  '$totalOnline online now',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    color: Theme.of(context).brightness == Brightness.dark
                                        ? const Color(0xFF6EE7B7)
                                        : UstadTheme.emeraldDark,
                                    fontFeatures: UstadTheme.tabular,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // 4b. Fixed 3x2 SliverGrid (mainAxisExtent: 112 for 1.3x font scale)
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    sliver: SliverGrid(
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        mainAxisExtent: 112,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (ctx, index) {
                          final t = TradeCategory.values[index];
                          final count = _workers
                              .where((w) =>
                                  w.isOnline && !w.isBusy && w.trade == t)
                              .length;
                          final isSelected = _selectedTrade == t;
                          final hasOnline = count > 0;
                          return InkWell(
                            onTap: () => setState(() =>
                                _selectedTrade = isSelected ? null : t),
                            borderRadius: BorderRadius.circular(18),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 160),
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? Theme.of(context).colorScheme.primary
                                    : Theme.of(context).cardColor,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: isSelected
                                      ? Theme.of(context).colorScheme.primary
                                      : Theme.of(context).dividerColor,
                                ),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? Colors.white.withValues(alpha: 0.20)
                                          : UstadTheme.brandTeal.withValues(
                                              alpha: Theme.of(context)
                                                          .brightness ==
                                                      Brightness.dark
                                                  ? 0.18
                                                  : 0.11,
                                            ),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Icon(
                                      _tradeIcon(t),
                                      size: 23,
                                      color: isSelected
                                          ? Colors.white
                                          : (Theme.of(context).brightness ==
                                                  Brightness.dark
                                              ? const Color(0xFF5EEAD4)
                                              : const Color(0xFF0F766E)),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      widget.isUrdu ? t.labelUr : t.labelEn,
                                      maxLines: 1,
                                      softWrap: false,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w800,
                                        color: isSelected
                                            ? Colors.white
                                            : Theme.of(context).colorScheme.onSurface,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '• $count online',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      fontFeatures: UstadTheme.tabular,
                                      color: hasOnline
                                          ? (isSelected
                                              ? Colors.white70
                                              : (Theme.of(context).brightness == Brightness.dark
                                                  ? const Color(0xFF6EE7B7)
                                                  : UstadTheme.emeraldDark))
                                          : (isSelected
                                              ? Colors.white60
                                              : Theme.of(context).colorScheme.onSurfaceVariant),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                        childCount: TradeCategory.values.length,
                      ),
                    ),
                  ),

                  // 5. Online Near You Strip
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Online near you',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                          TextButton(
                            onPressed: () =>
                                setState(() => _selectedTrade = null),
                            child: const Text('See all'),
                          ),
                        ],
                      ),
                    ),
                  ),

                  SliverToBoxAdapter(
                    child: _loading
                        ? const Padding(
                            padding: EdgeInsets.all(24),
                            child: Center(child: CircularProgressIndicator()),
                          )
                        : visible.isEmpty
                            ? Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(16, 0, 16, 24),
                                child: Container(
                                  padding: const EdgeInsets.all(18),
                                  decoration: BoxDecoration(
                                    color: Theme.of(context).cardColor,
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: Theme.of(context).dividerColor,
                                    ),
                                  ),
                                  child: Column(
                                    children: [
                                      Text(
                                        'No other verified pros are online in this category right now.',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurfaceVariant,
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      FilledButton(
                                        style: FilledButton.styleFrom(
                                          backgroundColor: Theme.of(context)
                                              .colorScheme
                                              .primary,
                                        ),
                                        onPressed: () => _openCompose(),
                                        child: const Text('Post a request anyway'),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            : SizedBox(
                                height: 184,
                                child: ListView.separated(
                                  padding: const EdgeInsets.fromLTRB(
                                      16, 0, 16, 20),
                                  scrollDirection: Axis.horizontal,
                                  itemCount: visible.length,
                                  separatorBuilder: (_, __) =>
                                      const SizedBox(width: 12),
                                  itemBuilder: (ctx, i) {
                                    final w = visible[i];
                                    final km = haversineKm(
                                      _centerLat,
                                      _centerLng,
                                      w.lat,
                                      w.lng,
                                    );
                                    return Container(
                                      width: 240,
                                      padding: const EdgeInsets.all(14),
                                      decoration: BoxDecoration(
                                        color: Theme.of(context).cardColor,
                                        borderRadius: BorderRadius.circular(18),
                                        border: Border.all(
                                          color: Theme.of(context).dividerColor,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withValues(alpha: 0.05),
                                            blurRadius: 10,
                                            offset: const Offset(0, 4),
                                          ),
                                        ],
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Row(
                                            children: [
                                              CircleAvatar(
                                                radius: 20,
                                                backgroundColor: Theme.of(context)
                                                    .colorScheme
                                                    .primaryContainer,
                                                child: Text(
                                                  _initials(w.fullName),
                                                  style: TextStyle(
                                                    color: Theme.of(context)
                                                        .colorScheme
                                                        .onPrimaryContainer,
                                                    fontWeight: FontWeight.w800,
                                                    fontSize: 13,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 10),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Row(
                                                      children: [
                                                        Flexible(
                                                          child: Text(
                                                            w.fullName,
                                                            maxLines: 1,
                                                            overflow:
                                                                TextOverflow
                                                                    .ellipsis,
                                                            style:
                                                                TextStyle(
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w800,
                                                              fontSize: 14,
                                                              color: Theme.of(context).colorScheme.onSurface,
                                                            ),
                                                          ),
                                                        ),
                                                        const SizedBox(width: 3),
                                                        const Icon(
                                                          Icons
                                                              .verified_rounded,
                                                          size: 15,
                                                          color: UstadTheme
                                                              .emerald,
                                                        ),
                                                      ],
                                                    ),
                                                    Text(
                                                      '${w.trade.labelEn} · $km km',
                                                      style: TextStyle(
                                                        fontSize: 11.5,
                                                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                                                        fontFeatures:
                                                            UstadTheme.tabular,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                          Text(
                                            '★ ${w.rating.toStringAsFixed(1)} · ${w.completedJobs} jobs done',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                              color: Theme.of(context).colorScheme.onSurface,
                                              fontFeatures: UstadTheme.tabular,
                                            ),
                                          ),
                                          SizedBox(
                                            width: double.infinity,
                                            height: 40,
                                            child: FilledButton(
                                              style: FilledButton.styleFrom(
                                                backgroundColor:
                                                    Theme.of(context).colorScheme.primary,
                                                foregroundColor: Theme.of(context).colorScheme.onPrimary,
                                                minimumSize:
                                                    const Size.fromHeight(40),
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                ),
                                              ),
                                              onPressed: () => _openCompose(
                                                trade: w.trade,
                                                directWorkerId: w.id,
                                              ),
                                              child: const Text(
                                                'Request visit',
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                              ),
                  ),

                  const SliverToBoxAdapter(child: SizedBox(height: 16)),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: Theme.of(context).cardColor,
        indicatorColor: Theme.of(context).colorScheme.primaryContainer,
        selectedIndex: _navIndex,
        onDestinationSelected: (idx) {
          setState(() => _navIndex = idx);
          if (idx == 1) _openMyJobsDialog();
          if (idx == 2) _openMyJobsDialog();
          if (idx == 3) _scaffoldKey.currentState?.openEndDrawer();
        },
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded,
                color: Theme.of(context).colorScheme.primary),
            label: 'Home',
          ),
          NavigationDestination(
            icon: const Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long_rounded,
                color: Theme.of(context).colorScheme.primary),
            label: 'Requests',
          ),
          NavigationDestination(
            icon: const Icon(Icons.chat_bubble_outline_rounded),
            selectedIcon: Icon(Icons.chat_bubble_rounded,
                color: Theme.of(context).colorScheme.primary),
            label: 'Messages',
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded,
                color: Theme.of(context).colorScheme.primary),
            label: 'Account',
          ),
        ],
      ),
    );
  }
}

class _HeroTrustChip extends StatelessWidget {
  final String label;
  const _HeroTrustChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFF0F766E).withValues(alpha: 0.28),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: const Color(0xFF5EEAD4).withValues(alpha: 0.40),
          width: 1,
        ),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Color(0xFFCCFBF1),
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
