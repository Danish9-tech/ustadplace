import 'package:flutter/material.dart';
import '../models/marketplace_models.dart';
import '../models/prd_models.dart';
import '../services/prd_service.dart';
import '../theme/ustad_theme.dart';
import '../widgets/figma_ui.dart';
import 'active_job_screen.dart';

/// PRD v1.1 — C03: Interested Technicians Selection Screen.
/// Displays technicians who tapped Accept (NO advance price or bidding).
class TechnicianSelectionScreen extends StatefulWidget {
  final JobRequest job;

  const TechnicianSelectionScreen({super.key, required this.job});

  @override
  State<TechnicianSelectionScreen> createState() =>
      _TechnicianSelectionScreenState();
}

class _TechnicianSelectionScreenState extends State<TechnicianSelectionScreen> {
  List<InterestedTechModel> _techs = const [];
  bool _loading = true;
  String? _selectingId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final rows =
        await CustomerPrdService.instance.fetchInterestedTechnicians(widget.job.id);
    if (!mounted) return;
    setState(() {
      _techs = rows;
      _loading = false;
    });
  }

  Future<void> _select(InterestedTechModel tech) async {
    setState(() => _selectingId = tech.technicianId);
    final res = await CustomerPrdService.instance.selectTechnicianForJob(
      jobId: widget.job.id,
      technicianId: tech.technicianId,
    );
    if (!mounted) return;
    setState(() => _selectingId = null);
    if (!res.ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.error ?? 'Could not select technician.')),
      );
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => ActiveJobScreen(
          jobId: widget.job.id,
          workerId: tech.technicianId,
          agreedPkr: 0,
          startPin: widget.job.startPin ?? '',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(title: const Text('Select technician')),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              FigmaLayeredCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const FigmaPulseDot(color: UstadTheme.emerald),
                        const SizedBox(width: 8),
                        Text(
                          'Request broadcast live',
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: UstadTheme.brandTeal,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      widget.job.titleEn,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'No advance price needed. Choose a technician to visit, inspect, and agree on a price together.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: isDark
                            ? const Color(0xFF94A3B8)
                            : UstadTheme.slateMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              FigmaSectionTitle(
                title: 'Interested technicians',
                subtitle: _techs.isEmpty
                    ? 'Pull down to refresh as technicians respond'
                    : '${_techs.length} accepted your request',
              ),
              const SizedBox(height: 12),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_techs.isEmpty)
                FigmaLayeredCard(
                  elevated: false,
                  child: Column(
                    children: [
                      const FigmaIconBadge(
                        icon: Icons.radar_rounded,
                        color: UstadTheme.brandTeal,
                        size: 56,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Finding nearby technicians…',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'When a verified Ustad accepts your request, they will appear here with ratings and experience.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: isDark
                              ? const Color(0xFF94A3B8)
                              : UstadTheme.slateMuted,
                        ),
                      ),
                    ],
                  ),
                )
              else
                ..._techs.map(
                  (tech) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: FigmaLayeredCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const FigmaIconBadge(
                                icon: Icons.engineering_outlined,
                                color: UstadTheme.brandTeal,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      tech.name,
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    Text(
                                      '${tech.trade} · ${tech.completedJobs} jobs done',
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        color: isDark
                                            ? const Color(0xFF94A3B8)
                                            : UstadTheme.slateMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              FigmaStatusPill(
                                label: tech.rating.toStringAsFixed(1),
                                accent: UstadTheme.amber,
                                icon: Icons.star_rounded,
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          FigmaPressScale(
                            onTap: _selectingId != null
                                ? null
                                : () => _select(tech),
                            child: SizedBox(
                              width: double.infinity,
                              child: FilledButton.icon(
                                onPressed: _selectingId != null
                                    ? null
                                    : () => _select(tech),
                                style: FilledButton.styleFrom(
                                  backgroundColor: UstadTheme.brandTeal,
                                  foregroundColor: Colors.white,
                                  minimumSize: const Size.fromHeight(48),
                                ),
                                icon: _selectingId == tech.technicianId
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Icon(Icons.check_circle_outline),
                                label: const Text('Select Technician'),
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
        ),
      ),
    );
  }
}
