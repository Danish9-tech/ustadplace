import 'package:flutter/material.dart';
import '../config/pro_config.dart';
import '../models/pro_models.dart';
import '../services/pro_supabase_service.dart';
import '../theme/pro_theme.dart';

class ProRadarTab extends StatefulWidget {
  final ProWorkerProfile worker;
  final bool isUrdu;
  final void Function(ProJobItem job) onOpenBid;

  const ProRadarTab({
    super.key,
    required this.worker,
    required this.isUrdu,
    required this.onOpenBid,
  });

  @override
  State<ProRadarTab> createState() => _ProRadarTabState();
}

class _ProRadarTabState extends State<ProRadarTab> {
  String? _tradeFilter;

  @override
  Widget build(BuildContext context) {
    final isUrdu = widget.isUrdu;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
      children: [
        Text(
          isUrdu ? 'طلب اور قریبی کام' : 'Demand Radar & Queue',
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.6,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Live demand zones and multi-trade open repair requests near you.',
          style: TextStyle(fontSize: 13, color: ProTheme.inkMuted),
        ),
        const SizedBox(height: 14),

        // Pilot Zones Horizontal Demand Strip
        // Increased height and made text flexible for 1.3x font scale
        SizedBox(
          height: 145,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: ProConfig.pilotZones.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (ctx, i) {
              final z = ProConfig.pilotZones[i];
              return Container(
                width: 185,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: z.surgeMultiplier > 1.0
                        ? ProTheme.emerald.withValues(alpha: 0.45)
                        : Colors.transparent,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: z.surgeMultiplier > 1.0
                                ? ProTheme.emerald.withValues(alpha: 0.16)
                                : ProTheme.mutedSurface,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            z.surgeMultiplier > 1.0
                                ? '${z.surgeMultiplier}x High Demand'
                                : 'Steady',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: z.surgeMultiplier > 1.0
                                  ? ProTheme.emeraldDark
                                  : ProTheme.inkMuted,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.local_fire_department_rounded,
                          size: 16,
                          color: ProTheme.amber,
                        ),
                      ],
                    ),
                    Text(
                      isUrdu ? z.nameUr : z.nameEn,
                      maxLines: 2,  // Increased from 1 to 2 for 1.3x font scale
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                    Text(
                      '${z.activeDemand} active homeowners',
                      style: const TextStyle(
                        fontSize: 11,
                        color: ProTheme.inkMuted,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 16),

        // Trade filter chips with flexible wrapping
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              label: const Text('All Trades'),
              selected: _tradeFilter == null,
              onSelected: (_) => setState(() => _tradeFilter = null),
              materialTapTargetSize: MaterialTapTargetSize.padded,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
            ...ProConfig.trades.map(
              (t) => ChoiceChip(
                label: Text(isUrdu ? t.labelUr : t.labelEn),
                selected: _tradeFilter == t.id,
                onSelected: (_) => setState(() => _tradeFilter = t.id),
                materialTapTargetSize: MaterialTapTargetSize.padded,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        StreamBuilder<List<ProJobItem>>(
          stream:
              ProSupabaseService.instance.watchOpenJobs(tradeFilter: _tradeFilter),
          builder: (ctx, snap) {
            final jobs = snap.data ?? [];
            if (jobs.isEmpty) {
              return const Card(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'No open requests in this filter right now.',
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }
            return Column(
              children: jobs.map((job) {
                final km = haversineKm(
                  widget.worker.lat,
                  widget.worker.lng,
                  job.lat,
                  job.lng,
                );
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Chip(
                                  label: Text(
                                    ProConfig.tradeMeta(job.trade).labelEn,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '$km km',
                                  style: const TextStyle(
                                    color: ProTheme.emeraldDark,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              job.offerPricePkr != null
                                  ? 'Rs. ${job.offerPricePkr}'
                                  : 'Open Bid',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                color: ProTheme.amber,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          isUrdu ? job.titleUr : job.titleEn,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${zoneLabel(job.neighborhoodId, isUrdu)} · ${job.description}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF0F766E),
                              foregroundColor: Colors.white,
                            ),
                            onPressed: () => widget.onOpenBid(job),
                            icon: const Icon(Icons.gavel_rounded, size: 18),
                            label: const Text('Send Quick Quote (0% Cut)'),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }
}
