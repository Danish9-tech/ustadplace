import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import '../config/app_config.dart';
import '../models/marketplace_models.dart';
import '../services/supabase_service.dart';
import '../theme/ustad_theme.dart';
import 'post_job_screen.dart';

class RadarHomeScreen extends StatefulWidget {
  final bool isUrdu;
  final bool isDark;
  final VoidCallback onToggleLanguage;
  final VoidCallback onToggleTheme;

  const RadarHomeScreen({
    super.key,
    required this.isUrdu,
    required this.isDark,
    required this.onToggleLanguage,
    required this.onToggleTheme,
  });

  @override
  State<RadarHomeScreen> createState() => _RadarHomeScreenState();
}

class _RadarHomeScreenState extends State<RadarHomeScreen> {
  final MapController _mapController = MapController();
  TradeCategory? _selectedTrade;
  List<WorkerProfile> _workers = [];
  List<NeighborhoodZone> _zones = [];
  String _selectedZoneId = AppConfig.defaultZoneId;
  double _centerLat = AppConfig.defaultRadarLat;
  double _centerLng = AppConfig.defaultRadarLng;
  bool _loading = true;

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
      ]);
      final fetchedZones = results[0] as List<NeighborhoodZone>;
      final fetchedWorkers = results[1] as List<WorkerProfile>;
      if (!mounted) return;
      setState(() {
        _zones = fetchedZones;
        _workers = fetchedWorkers;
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

  void _openWorkerInspector(WorkerProfile worker) {
    final distKm = haversineKm(_centerLat, _centerLng, worker.lat, worker.lng);
    final eta = estimateEtaMinutes(distKm);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: widget.isDark ? const Color(0xFF111827) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: UstadTheme.emerald.withValues(alpha: 0.16),
                    child: Text(
                      worker.fullName.isNotEmpty ? worker.fullName[0] : 'U',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 20,
                        color: UstadTheme.emeraldDark,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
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
                ],
              ),
              const SizedBox(height: 16),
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
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: widget.isDark
                        ? UstadTheme.emerald
                        : UstadTheme.obsidian,
                    foregroundColor:
                        widget.isDark ? UstadTheme.obsidian : Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => PostJobScreen(
                          initialTrade: worker.trade,
                          directWorkerId: worker.id,
                          zoneId: _selectedZoneId,
                          lat: _centerLat,
                          lng: _centerLng,
                        ),
                      ),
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visibleWorkers;
    final tileUrl = widget.isDark
        ? 'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png'
        : 'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png';

    return Scaffold(
      body: Stack(
        children: [
          // 1. Edge-to-Edge Live Interactive Map
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: LatLng(_centerLat, _centerLng),
              initialZoom: 14,
            ),
            children: [
              TileLayer(
                urlTemplate: tileUrl,
                subdomains: const ['a', 'b', 'c'],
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
                        color: UstadTheme.emerald.withValues(alpha: 0.25),
                        border: Border.all(color: UstadTheme.emerald, width: 3),
                      ),
                      child: const Center(
                        child: CircleAvatar(
                          radius: 6,
                          backgroundColor: UstadTheme.emeraldDark,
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
          ),

          // 2. Floating Translucent Top Glass Header
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: (widget.isDark
                              ? const Color(0xFF09090B)
                              : Colors.white)
                          .withValues(alpha: 0.86),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.16),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Text(
                          'UstadPlace',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _zones.isEmpty
                              ? Text(
                                  widget.isUrdu ? 'لائیو ریڈار' : 'Live Radar',
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12),
                                )
                              : DropdownButtonHideUnderline(
                                  child: DropdownButton<String>(
                                    value: _zones.any((z) => z.id == _selectedZoneId)
                                        ? _selectedZoneId
                                        : _zones.first.id,
                                    isDense: true,
                                    isExpanded: true,
                                    items: _zones
                                        .map(
                                          (z) => DropdownMenuItem(
                                            value: z.id,
                                            child: Text(
                                              widget.isUrdu ? z.nameUr : z.nameEn,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(fontSize: 12),
                                            ),
                                          ),
                                        )
                                        .toList(),
                                    onChanged: (nextId) {
                                      if (nextId == null) return;
                                      final z = _zones.firstWhere((e) => e.id == nextId);
                                      setState(() {
                                        _selectedZoneId = z.id;
                                        _centerLat = z.lat;
                                        _centerLng = z.lng;
                                      });
                                      _mapController.move(
                                        LatLng(z.lat, z.lng),
                                        14,
                                      );
                                    },
                                  ),
                                ),
                        ),
                        IconButton(
                          onPressed: _lockLiveGps,
                          icon: const Icon(
                            Icons.my_location_rounded,
                            color: UstadTheme.emeraldDark,
                            size: 20,
                          ),
                          tooltip: 'Use GPS',
                        ),
                        IconButton(
                          onPressed: widget.onToggleLanguage,
                          icon: Text(
                            widget.isUrdu ? 'EN' : 'اردو',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: widget.onToggleTheme,
                          icon: Icon(
                            widget.isDark
                                ? Icons.light_mode_rounded
                                : Icons.dark_mode_rounded,
                            size: 19,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          // 3. Yango-Style Draggable Bottom Sheet (0.38 / 0.72 / 0.94)
          DraggableScrollableSheet(
            initialChildSize: 0.38,
            minChildSize: 0.30,
            maxChildSize: 0.92,
            snap: true,
            snapSizes: const [0.38, 0.72, 0.92],
            builder: (ctx, scrollController) {
              return Container(
                decoration: BoxDecoration(
                  color: widget.isDark ? const Color(0xFF0D111A) : Colors.white,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(32),
                  ),
                  boxShadow: const [
                    BoxShadow(color: Colors.black26, blurRadius: 24),
                  ],
                ),
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
                  children: [
                    Center(
                      child: Container(
                        width: 44,
                        height: 5,
                        decoration: BoxDecoration(
                          color: Colors.grey.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Voice Orb Hold-to-Speak Primary CTA
                    GestureDetector(
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => PostJobScreen(
                              initialTrade: _selectedTrade ?? TradeCategory.plumber,
                              zoneId: _selectedZoneId,
                              lat: _centerLat,
                              lng: _centerLng,
                              autoStartVoice: true,
                            ),
                          ),
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [UstadTheme.emeraldDark, UstadTheme.emerald],
                          ),
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: const BoxDecoration(
                                color: UstadTheme.obsidian,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.mic_rounded,
                                color: UstadTheme.emerald,
                              ),
                            )
                                .animate(onPlay: (c) => c.repeat(reverse: true))
                                .scaleXY(begin: 1.0, end: 1.08, duration: 900.ms),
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
                                      fontSize: 15,
                                    ),
                                  ),
                                  const Text(
                                    '15s Urdu Voice → AI PKR Estimate & Live Bids',
                                    style: TextStyle(
                                      color: UstadTheme.obsidian,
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
                    const SizedBox(height: 14),

                    // Horizontal 6-Trade Chips
                    SizedBox(
                      height: 40,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text('All (${_workers.where((w) => w.isOnline && !w.isBusy).length})'),
                              selected: _selectedTrade == null,
                              onSelected: (_) => setState(() => _selectedTrade = null),
                            ),
                          ),
                          ...TradeCategory.values.map(
                            (t) => Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text(widget.isUrdu ? t.labelUr : t.labelEn),
                                selected: _selectedTrade == t,
                                onSelected: (_) => setState(() => _selectedTrade = t),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    Text(
                      widget.isUrdu
                          ? 'قریبی تصدیق شدہ استاد (${visible.length})'
                          : 'Nearby Verified Technicians (${visible.length})',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 10),

                    if (_loading)
                      const Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (visible.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(20),
                        child: Text(
                          'No online technicians match this trade right now.',
                          textAlign: TextAlign.center,
                        ),
                      )
                    else
                      ...visible.map((w) {
                        final km = haversineKm(_centerLat, _centerLng, w.lat, w.lng);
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
                              child: const Icon(
                                Icons.verified_user_rounded,
                                color: UstadTheme.emeraldDark,
                              ),
                            ),
                            title: Text(
                              widget.isUrdu ? w.fullNameUr : w.fullName,
                              style: const TextStyle(fontWeight: FontWeight.w800),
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
              );
            },
          ),
        ],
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
