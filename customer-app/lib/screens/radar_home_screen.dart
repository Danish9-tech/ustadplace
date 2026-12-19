import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config/app_config.dart';
import '../models/marketplace_models.dart';
import '../services/supabase_service.dart';
import '../theme/ustad_theme.dart';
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
  bool _gpsLocked = false;
  bool _showMapExpanded = false;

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
    try {
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.deniedForever ||
          perm == LocationPermission.denied) {
        return;
      }
      final pos = await Geolocator.getCurrentPosition();
      if (!mounted) return;
      setState(() {
        _centerLat = pos.latitude;
        _centerLng = pos.longitude;
        _gpsLocked = true;
      });
      _mapController.move(LatLng(_centerLat, _centerLng), 14.5);
    } catch (_) {}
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

  String _currentLocationHeadline() {
    if (_loading) {
      return widget.isUrdu
          ? 'آپ کا مقام تلاش کیا جا رہا ہے 🌍'
          : 'Finding your location 🌍';
    }
    if (_gpsLocked) {
      return widget.isUrdu ? 'لائیو GPS مقام 📍' : 'Live GPS Locked 📍';
    }
    final z = _zones.where((e) => e.id == _selectedZoneId).toList();
    if (z.isNotEmpty) {
      return widget.isUrdu ? z.first.nameUr : z.first.nameEn;
    }
    return widget.isUrdu ? 'قریبی سروس زون' : 'Nearby Service Zone';
  }

  void _openCompose({TradeCategory? trade, bool autoVoice = false, String? directWorkerId}) {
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
              onPressed: () {
                launchUrl(
                  Uri.parse('https://wa.me/923000000000'),
                  mode: LaunchMode.externalApplication,
                );
              },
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

  void _openWorkerInspector(WorkerProfile worker) {
    final distKm = haversineKm(_centerLat, _centerLng, worker.lat, worker.lng);
    final eta = estimateEtaMinutes(distKm);
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor:
                          UstadTheme.emerald.withValues(alpha: 0.16),
                      child: Text(
                        worker.fullName.isNotEmpty ? worker.fullName[0] : 'U',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 20,
                          color: UstadTheme.emeraldDark,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.isUrdu ? worker.fullNameUr : worker.fullName,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            '${worker.trade.labelEn} · CNIC Verified · ★ ${worker.rating.toStringAsFixed(1)}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: UstadTheme.emeraldDark,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    _StatChip(label: 'Distance', value: '$distKm km'),
                    const SizedBox(width: 8),
                    _StatChip(label: 'Arrival', value: '~$eta min'),
                    const SizedBox(width: 8),
                    _StatChip(
                      label: 'Base Rate',
                      value: formatPkr(worker.startingRatePkr),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  worker.bioEn,
                  style: const TextStyle(fontSize: 13, height: 1.45),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: UstadTheme.yangoRed,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      _openCompose(
                        trade: worker.trade,
                        directWorkerId: worker.id,
                      );
                    },
                    child: Text(
                      widget.isUrdu
                          ? 'براہِ راست بلائیں'
                          : 'Request Directly (${formatPkr(worker.startingRatePkr)}+)',
                      style: const TextStyle(fontWeight: FontWeight.w800),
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

  void _openSupportDialog() {
    final subjectCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    String category = 'safety';

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Dialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Customer Support & SOS',
                          style: TextStyle(
                              fontSize: 18, fontWeight: FontWeight.w900),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: category,
                    decoration: const InputDecoration(
                      labelText: 'Category',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'safety', child: Text('Safety / SOS')),
                      DropdownMenuItem(value: 'dispute', child: Text('Service / Job Issue')),
                      DropdownMenuItem(value: 'payment', child: Text('Pricing Question')),
                    ],
                    onChanged: (v) {
                      if (v != null) setModalState(() => category = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: subjectCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Subject',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: descCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Details',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 14),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: UstadTheme.yangoRed,
                      minimumSize: const Size.fromHeight(48),
                    ),
                    onPressed: () async {
                      if (subjectCtrl.text.trim().isEmpty) return;
                      final res = await CustomerSupabaseService.instance
                          .submitSupportTicket(
                        category: category,
                        subject: subjectCtrl.text,
                        description: descCtrl.text,
                      );
                      if (ctx.mounted) Navigator.of(ctx).pop();
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            res.ok
                                ? 'Support ticket submitted — team notified.'
                                : (res.error ?? 'Could not submit ticket.'),
                          ),
                        ),
                      );
                    },
                    child: const Text('Submit Support Ticket'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  IconData _tradeIcon(TradeCategory t) {
    switch (t) {
      case TradeCategory.electrician:
        return Icons.electrical_services_rounded;
      case TradeCategory.plumber:
        return Icons.plumbing_rounded;
      case TradeCategory.acTech:
        return Icons.ac_unit_rounded;
      case TradeCategory.carpenter:
        return Icons.carpenter_rounded;
      case TradeCategory.sanitary:
        return Icons.water_drop_rounded;
      case TradeCategory.painter:
        return Icons.format_paint_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visibleWorkers;
    final activeOrOpenJobs = _myJobs
        .where((j) =>
            j.status == 'open' ||
            j.status == 'assigned' ||
            j.status == 'arriving')
        .toList();

    final mapWidget = _isFlutterTest
        ? Container(
            color: const Color(0xFF0F172A),
            alignment: Alignment.center,
            child: const Text(
              'Live Google Map Preview',
              style: TextStyle(color: Colors.white70),
            ),
          )
        : FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: LatLng(_centerLat, _centerLng),
              initialZoom: 14,
            ),
            children: [
              TileLayer(
                urlTemplate: widget.isDark
                    ? 'https://basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png'
                    : 'https://mt{s}.google.com/vt/lyrs=m&x={x}&y={y}&z={z}',
                subdomains: widget.isDark
                    ? const ['a', 'b', 'c', 'd']
                    : const ['0', '1', '2', '3'],
                userAgentPackageName: AppConfig.bundleId,
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: LatLng(_centerLat, _centerLng),
                    width: 40,
                    height: 40,
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: UstadTheme.yangoRed.withValues(alpha: 0.25),
                        border:
                            Border.all(color: UstadTheme.yangoRed, width: 3),
                      ),
                      child: const Center(
                        child: CircleAvatar(
                          radius: 6,
                          backgroundColor: UstadTheme.yangoRedDark,
                        ),
                      ),
                    ),
                  ),
                  ...visible.map(
                    (w) => Marker(
                      point: LatLng(w.lat, w.lng),
                      width: 46,
                      height: 46,
                      child: GestureDetector(
                        onTap: () => _openWorkerInspector(w),
                        child: Container(
                          decoration: BoxDecoration(
                            color: UstadTheme.obsidian,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: UstadTheme.emerald,
                              width: 2.5,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Colors.black38,
                                blurRadius: 8,
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.handyman_rounded,
                            color: UstadTheme.emerald,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          );

    return Scaffold(
      key: _scaffoldKey,
      drawer: Drawer(
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                color: UstadTheme.yangoRed,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Transform(
                      transform: Matrix4.skewX(-0.14),
                      child: const Text(
                        'USTADPLACE',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _customerProfile?.fullName ??
                          CustomerSupabaseService.instance.currentUserName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (_customerProfile?.phone.isNotEmpty == true)
                      Text(
                        _customerProfile!.phone,
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 12),
                      ),
                  ],
                ),
              ),
              ListTile(
                leading: const Icon(Icons.add_circle_outline_rounded),
                title: const Text('Book New Technician'),
                onTap: () {
                  Navigator.of(context).pop();
                  _openCompose();
                },
              ),
              ListTile(
                leading: const Icon(Icons.history_rounded),
                title: Text('My Repairs & Bids (${_myJobs.length})'),
                onTap: () {
                  Navigator.of(context).pop();
                  _openMyJobsDialog();
                },
              ),
              ListTile(
                leading: const Icon(Icons.support_agent_rounded),
                title: const Text('Safety & Support Ticket'),
                onTap: () {
                  Navigator.of(context).pop();
                  _openSupportDialog();
                },
              ),
              const Divider(),
              SwitchListTile(
                title: const Text('Urdu Interface (اردو)'),
                value: widget.isUrdu,
                onChanged: (_) => widget.onToggleLanguage(),
              ),
              SwitchListTile(
                title: const Text('Dark Mode'),
                value: widget.isDark,
                onChanged: (_) => widget.onToggleTheme(),
              ),
              const Spacer(),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.logout_rounded, color: UstadTheme.crimson),
                title: const Text(
                  'Sign Out',
                  style: TextStyle(
                      color: UstadTheme.crimson, fontWeight: FontWeight.w700),
                ),
                onTap: () async {
                  Navigator.of(context).pop();
                  await CustomerSupabaseService.instance.signOut();
                  widget.onSignedOut?.call();
                },
              ),
            ],
          ),
        ),
      ),
      body: Stack(
        children: [
          // Background Layer: Yango Red Hero Header OR Full Interactive Google Map
          if (_showMapExpanded)
            Positioned.fill(child: mapWidget)
          else
            Positioned.fill(
              child: Container(
                color: UstadTheme.yangoRed,
                child: SafeArea(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Top Bar: YANGO LITE-style bold italic USTADPLACE + menu
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 14, 16, 10),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: Transform(
                                transform: Matrix4.skewX(-0.14),
                                child: const Text(
                                  'USTADPLACE',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 24,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -0.9,
                                  ),
                                ),
                              ),
                            ),
                            Row(
                              children: [
                                if (activeOrOpenJobs.isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(right: 6),
                                    child: ActionChip(
                                      backgroundColor: Colors.white,
                                      label: Text(
                                        '${activeOrOpenJobs.length} Active',
                                        style: const TextStyle(
                                          color: UstadTheme.yangoRed,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 12,
                                        ),
                                      ),
                                      onPressed: _openMyJobsDialog,
                                    ),
                                  ),
                                IconButton(
                                  onPressed: () => setState(
                                      () => _showMapExpanded = true),
                                  icon: const Icon(
                                    Icons.map_outlined,
                                    color: Colors.white,
                                  ),
                                  tooltip: 'Open Live Map',
                                ),
                                IconButton(
                                  onPressed: () =>
                                      _scaffoldKey.currentState?.openDrawer(),
                                  icon: const Icon(
                                    Icons.menu_rounded,
                                    color: Colors.white,
                                    size: 28,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      // Expressive Headline ("Finding your location 🌍" -> sector)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(22, 18, 22, 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _currentLocationHeadline(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 32,
                                fontWeight: FontWeight.w900,
                                height: 1.08,
                                letterSpacing: -0.8,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                if (_zones.isNotEmpty)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.18),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: DropdownButtonHideUnderline(
                                      child: DropdownButton<String>(
                                        dropdownColor: UstadTheme.yangoRedDark,
                                        iconEnabledColor: Colors.white,
                                        value: _zones.any(
                                                (z) => z.id == _selectedZoneId)
                                            ? _selectedZoneId
                                            : _zones.first.id,
                                        isDense: true,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 12,
                                        ),
                                        items: _zones
                                            .map(
                                              (z) => DropdownMenuItem(
                                                value: z.id,
                                                child: Text(widget.isUrdu
                                                    ? z.nameUr
                                                    : z.nameEn),
                                              ),
                                            )
                                            .toList(),
                                        onChanged: (nextId) {
                                          if (nextId == null) return;
                                          final z = _zones.firstWhere(
                                              (e) => e.id == nextId);
                                          setState(() {
                                            _selectedZoneId = z.id;
                                            _centerLat = z.lat;
                                            _centerLng = z.lng;
                                            _gpsLocked = false;
                                          });
                                        },
                                      ),
                                    ),
                                  ),
                                ActionChip(
                                  backgroundColor:
                                      Colors.white.withValues(alpha: 0.2),
                                  side: BorderSide.none,
                                  avatar: const Icon(
                                    Icons.my_location_rounded,
                                    color: Colors.white,
                                    size: 16,
                                  ),
                                  label: const Text(
                                    'Use GPS',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                  onPressed: _lockLiveGps,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          if (_showMapExpanded)
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    FloatingActionButton.small(
                      heroTag: 'cust_map_back',
                      backgroundColor: Colors.white,
                      foregroundColor: UstadTheme.obsidian,
                      onPressed: () =>
                          setState(() => _showMapExpanded = false),
                      child: const Icon(Icons.arrow_back_rounded),
                    ),
                    FloatingActionButton.small(
                      heroTag: 'cust_gps_btn',
                      backgroundColor: Colors.white,
                      foregroundColor: UstadTheme.yangoRed,
                      onPressed: _lockLiveGps,
                      child: const Icon(Icons.my_location_rounded),
                    ),
                  ],
                ),
              ),
            ),

          // Rounded White Draggable Sheet (Yango Lite Style)
          DraggableScrollableSheet(
            initialChildSize: _showMapExpanded ? 0.36 : 0.62,
            minChildSize: 0.30,
            maxChildSize: 0.92,
            snap: true,
            snapSizes: const [0.36, 0.62, 0.92],
            builder: (ctx, scrollController) {
              return Container(
                decoration: BoxDecoration(
                  color: widget.isDark ? const Color(0xFF0D111A) : Colors.white,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(30),
                  ),
                  boxShadow: const [
                    BoxShadow(color: Colors.black26, blurRadius: 24),
                  ],
                ),
                child: RefreshIndicator(
                  onRefresh: _loadData,
                  child: ListView(
                    controller: scrollController,
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
                    children: [
                      Center(
                        child: Container(
                          width: 44,
                          height: 4.5,
                          decoration: BoxDecoration(
                            color: Colors.grey.withValues(alpha: 0.38),
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      if (_customerProfile?.isBlocked == true) ...[
                        Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF2F2),
                            borderRadius: BorderRadius.circular(18),
                            border:
                                Border.all(color: const Color(0xFFFCA5A5)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.block_rounded,
                                  color: UstadTheme.crimson),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  _customerProfile?.blockedReason?.isNotEmpty ==
                                          true
                                      ? 'Account restricted: ${_customerProfile!.blockedReason}'
                                      : 'Your account is restricted from posting new jobs.',
                                  style: const TextStyle(
                                    color: UstadTheme.crimson,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      // Yango Search / Destination Bar -> Describe Repair
                      InkWell(
                        onTap: () => _openCompose(autoVoice: false),
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 15),
                          decoration: BoxDecoration(
                            color: widget.isDark
                                ? const Color(0xFF1E293B)
                                : const Color(0xFFF3F4F6),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.search_rounded,
                                color: UstadTheme.yangoRed,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  widget.isUrdu
                                      ? 'کون سا کام کروانا ہے؟ یہاں لکھیں'
                                      : 'What needs fixing? Describe or speak',
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    color: widget.isDark
                                        ? Colors.white70
                                        : Colors.grey.shade700,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: UstadTheme.yangoRed,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: const Text(
                                  'Book Now',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Voice Orb Hold-to-Speak Primary CTA
                      GestureDetector(
                        onTap: () => _openCompose(autoVoice: true),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 13,
                          ),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [
                                UstadTheme.emeraldDark,
                                UstadTheme.emerald
                              ],
                            ),
                            borderRadius: BorderRadius.circular(22),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: const BoxDecoration(
                                  color: UstadTheme.obsidian,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.mic_rounded,
                                  color: UstadTheme.emerald,
                                ),
                              )
                                  .animate(
                                      onPlay: (c) => c.repeat(reverse: true))
                                  .scaleXY(
                                      begin: 1.0, end: 1.08, duration: 900.ms),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      widget.isUrdu
                                          ? 'بول کر بتائیں · فوری پوسٹ'
                                          : 'Hold to Speak / بول کر بتائیں',
                                      style: const TextStyle(
                                        color: UstadTheme.obsidian,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 14.5,
                                      ),
                                    ),
                                    const Text(
                                      'Voice Note & Photos → Compare Live Quotations',
                                      style: TextStyle(
                                        color: UstadTheme.brandInk,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.arrow_forward_rounded,
                                color: UstadTheme.obsidian,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Active / Open Jobs Strip (if customer has jobs)
                      if (activeOrOpenJobs.isNotEmpty) ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Expanded(
                              child: Text(
                                'Your Active Requests',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    fontWeight: FontWeight.w800, fontSize: 14),
                              ),
                            ),
                            TextButton(
                              onPressed: _openMyJobsDialog,
                              child: const Text('View All →'),
                            ),
                          ],
                        ),
                        for (final job in activeOrOpenJobs.take(2))
                          Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: ListTile(
                              onTap: () {
                                if (job.status == 'open') {
                                  Navigator.of(context)
                                      .push(
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              LiveBiddingScreen(job: job),
                                        ),
                                      )
                                      .then((_) => _loadData());
                                } else if (job.assignedWorkerId != null) {
                                  Navigator.of(context)
                                      .push(
                                        MaterialPageRoute(
                                          builder: (_) => ActiveJobScreen(
                                            jobId: job.id,
                                            workerId: job.assignedWorkerId!,
                                            agreedPkr:
                                                job.offerPricePkr ?? 1000,
                                            startPin: job.startPin ?? '----',
                                          ),
                                        ),
                                      )
                                      .then((_) => _loadData());
                                }
                              },
                              leading: CircleAvatar(
                                backgroundColor: UstadTheme.yangoRed
                                    .withValues(alpha: 0.12),
                                child: Icon(
                                  _tradeIcon(job.trade),
                                  color: UstadTheme.yangoRed,
                                ),
                              ),
                              title: Text(
                                job.titleEn,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800),
                              ),
                              subtitle: Text(
                                '${job.trade.labelEn} · ${job.status.toUpperCase()} · ${formatPkr(job.offerPricePkr)}',
                                style: const TextStyle(fontSize: 12),
                              ),
                              trailing: const Icon(Icons.chevron_right_rounded),
                            ),
                          ),
                        const SizedBox(height: 8),
                      ],

                      // Modern Bento Category Grid with Live Online Counts (D-006, D-007)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            widget.isUrdu
                                ? 'سروس منتخب کریں'
                                : 'All Repair Categories',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                              color: UstadTheme.brandInk,
                            ),
                          ),
                          if (_selectedTrade != null)
                            TextButton(
                              onPressed: () =>
                                  setState(() => _selectedTrade = null),
                              child: Text(
                                'Show All (${_workers.where((w) => w.isOnline && !w.isBusy).length})',
                                style: const TextStyle(fontSize: 12),
                              ),
                            )
                          else
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: UstadTheme.onlineSoftBg,
                                borderRadius: BorderRadius.circular(
                                    UstadTheme.pillRadius),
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
                                    '${_workers.where((w) => w.isOnline && !w.isBusy).length} Online',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: UstadTheme.emeraldDark,
                                      fontFeatures: UstadTheme.tabular,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      GridView.count(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisCount: 2,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        childAspectRatio: 1.9,
                        children: TradeCategory.values.map((t) {
                          final onlineCount = _workers
                              .where((w) =>
                                  w.isOnline && !w.isBusy && w.trade == t)
                              .length;
                          final isSelected = _selectedTrade == t;
                          final hasOnline = onlineCount > 0;
                          return InkWell(
                            onTap: () => setState(() =>
                                _selectedTrade = isSelected ? null : t),
                            borderRadius: BorderRadius.circular(18),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? UstadTheme.brandInk
                                    : UstadTheme.surfaceCard,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: isSelected
                                      ? UstadTheme.brandInk
                                      : UstadTheme.borderHairline,
                                  width: 1.2,
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x080F172A),
                                    blurRadius: 12,
                                    offset: Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Icon(
                                        _tradeIcon(t),
                                        size: 20,
                                        color: isSelected
                                            ? UstadTheme.emerald
                                            : UstadTheme.brandTeal,
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 7,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: hasOnline
                                              ? (isSelected
                                                  ? UstadTheme.emerald
                                                      .withValues(alpha: 0.22)
                                                  : UstadTheme.onlineSoftBg)
                                              : (isSelected
                                                  ? Colors.white12
                                                  : const Color(0xFFF1F5F9)),
                                          borderRadius: BorderRadius.circular(
                                              UstadTheme.pillRadius),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Container(
                                              width: 6,
                                              height: 6,
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                color: hasOnline
                                                    ? UstadTheme.emerald
                                                    : UstadTheme.slateMuted,
                                              ),
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              '$onlineCount Online',
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w800,
                                                fontFeatures:
                                                    UstadTheme.tabular,
                                                color: hasOnline
                                                    ? (isSelected
                                                        ? UstadTheme.emerald
                                                        : UstadTheme
                                                            .emeraldDark)
                                                    : (isSelected
                                                        ? Colors.white70
                                                        : UstadTheme
                                                            .slateMuted),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  Text(
                                    widget.isUrdu ? t.labelUr : t.labelEn,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                      color: isSelected
                                          ? Colors.white
                                          : UstadTheme.brandInk,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 14),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              widget.isUrdu
                                  ? 'قریبی تصدیق شدہ استاد (${visible.length})'
                                  : 'Nearby Verified Technicians (${visible.length})',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () => setState(
                                () => _showMapExpanded = !_showMapExpanded),
                            icon: Icon(
                              _showMapExpanded
                                  ? Icons.view_agenda_outlined
                                  : Icons.map_outlined,
                              size: 16,
                            ),
                            label: Text(
                                _showMapExpanded ? 'Show Home' : 'Google Map'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),

                      if (_loading)
                        const Padding(
                          padding: EdgeInsets.all(24),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else if (visible.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            children: [
                              const Text(
                                'No online technicians match this trade right now — post a request and nearby verified Ustads will bid.',
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 10),
                              OutlinedButton(
                                onPressed: () => _openCompose(),
                                child: const Text('Post Request Anyway'),
                              ),
                            ],
                          ),
                        )
                      else
                        ...visible.map((w) {
                          final km = haversineKm(
                              _centerLat, _centerLng, w.lat, w.lng);
                          return Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: ListTile(
                              onTap: () => _openWorkerInspector(w),
                              leading: CircleAvatar(
                                backgroundColor:
                                    UstadTheme.emerald.withValues(alpha: 0.16),
                                child: Icon(
                                  _tradeIcon(w.trade),
                                  color: UstadTheme.emeraldDark,
                                ),
                              ),
                              title: Text(
                                widget.isUrdu ? w.fullNameUr : w.fullName,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800),
                              ),
                              subtitle: Text(
                                '${w.trade.labelEn} · ★ ${w.rating.toStringAsFixed(1)} · ${formatPkr(w.startingRatePkr)}+',
                              ),
                              trailing: Text(
                                '$km km',
                                style: const TextStyle(
                                  color: UstadTheme.emeraldDark,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          );
                        }),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  void _openMyJobsDialog() {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460, maxHeight: 520),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 12, 6),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'My Repairs & Bookings',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w900),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              if (_myJobs.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(28),
                  child: Text('You have not posted any repair requests yet.'),
                )
              else
                Flexible(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(14),
                    itemCount: _myJobs.length,
                    itemBuilder: (_, i) {
                      final job = _myJobs[i];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          title: Text(
                            job.titleEn,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          subtitle: Text(
                            '${job.trade.labelEn} · ${job.status.toUpperCase()} · ${formatPkr(job.offerPricePkr)}',
                          ),
                          trailing: job.status == 'open'
                              ? TextButton(
                                  onPressed: () {
                                    Navigator.of(ctx).pop();
                                    Navigator.of(context)
                                        .push(
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                LiveBiddingScreen(job: job),
                                          ),
                                        )
                                        .then((_) => _loadData());
                                  },
                                  child: const Text('View Bids'),
                                )
                              : (job.assignedWorkerId != null &&
                                      (job.status == 'assigned' ||
                                          job.status == 'arriving'))
                                  ? TextButton(
                                      onPressed: () {
                                        Navigator.of(ctx).pop();
                                        Navigator.of(context)
                                            .push(
                                              MaterialPageRoute(
                                                builder: (_) => ActiveJobScreen(
                                                  jobId: job.id,
                                                  workerId:
                                                      job.assignedWorkerId!,
                                                  agreedPkr:
                                                      job.offerPricePkr ?? 1000,
                                                  startPin:
                                                      job.startPin ?? '----',
                                                ),
                                              ),
                                            )
                                            .then((_) => _loadData());
                                      },
                                      child: const Text('Open'),
                                    )
                                  : null,
                        ),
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
}

class _StatChip extends StatelessWidget {
  final String label;
  final String value;
  const _StatChip({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: UstadTheme.emerald.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 10)),
            const SizedBox(height: 2),
            Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}
