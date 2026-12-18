import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import '../models/marketplace_models.dart';
import '../services/file_reader.dart';
import '../services/supabase_service.dart';
import '../theme/ustad_theme.dart';
import 'live_bidding_screen.dart';

class PostJobScreen extends StatefulWidget {
  final TradeCategory initialTrade;
  final String? directWorkerId;
  final String zoneId;
  final double lat;
  final double lng;
  final bool autoStartVoice;

  const PostJobScreen({
    super.key,
    required this.initialTrade,
    this.directWorkerId,
    required this.zoneId,
    required this.lat,
    required this.lng,
    this.autoStartVoice = false,
  });

  @override
  State<PostJobScreen> createState() => _PostJobScreenState();
}

class _PostJobScreenState extends State<PostJobScreen> {
  final AudioRecorder _recorder = AudioRecorder();
  final TextEditingController _descCtrl = TextEditingController();
  final TextEditingController _addressCtrl = TextEditingController(
    text: 'Near main road',
  );
  late TradeCategory _trade;
  int _offerPkr = 1200;
  bool _recording = false;
  bool _analyzing = false;
  bool _submitting = false;
  String? _recordedAudioBase64;
  String? _aiSummary;

  @override
  void initState() {
    super.initState();
    _trade = widget.initialTrade;
  }

  @override
  void dispose() {
    _recorder.dispose();
    _descCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  Future<void> _toggleRecord() async {
    if (_recording) {
      final path = await _recorder.stop();
      setState(() => _recording = false);
      if (path != null) {
        final bytes = await readRecordedAudioBytes(path);
        _recordedAudioBase64 = base64Encode(bytes);
        await _runAiEstimator();
      }
      return;
    }

    if (await _recorder.hasPermission()) {
      final outPath = kIsWeb
          ? ''
          : '${(await getTemporaryDirectory()).path}/ustad_voice.m4a';
      await _recorder.start(const RecordConfig(), path: outPath);
      setState(() => _recording = true);
    }
  }

  Future<void> _runAiEstimator() async {
    setState(() => _analyzing = true);
    try {
      final res = await CustomerSupabaseService.instance.analyzeJobWithGemini(
        text: _descCtrl.text.trim(),
        audioBase64: _recordedAudioBase64,
        audioMimeType: 'audio/mp4',
        neighborhood: widget.zoneId,
      );
      if (!mounted) return;
      setState(() {
        _trade = res.trade;
        _offerPkr = res.suggestedPkr;
        _aiSummary = '${res.titleEn} · Est ${res.minPkr}-${res.maxPkr} PKR';
        if (_descCtrl.text.trim().isEmpty && res.transcript.isNotEmpty) {
          _descCtrl.text = res.transcript;
        }
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _analyzing = false);
    }
  }

  Future<void> _submitJob() async {
    if (_submitting) return;
    if (_descCtrl.text.trim().isEmpty && _recordedAudioBase64 == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Describe the repair or record Urdu voice note.')),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final created = await CustomerSupabaseService.instance.createJobRequest(
        trade: _trade,
        titleEn: _descCtrl.text.trim().isEmpty
            ? '${_trade.labelEn} Repair Request'
            : _descCtrl.text.trim(),
        titleUr: '${_trade.labelUr} کی فوری ضرورت',
        description: _descCtrl.text.trim(),
        neighborhoodId: widget.zoneId,
        lat: widget.lat,
        lng: widget.lng,
        addressNote: _addressCtrl.text.trim(),
        offerPricePkr: _offerPkr,
        directWorkerId: widget.directWorkerId,
      );

      if (!mounted) return;
      if (created != null) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => LiveBiddingScreen(job: created),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Please sign in first to broadcast live jobs.')),
        );
      }
    } on CustomerBlockedException catch (e) {
      if (!mounted) return;
      showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Account Restricted'),
          content: Text(e.reason),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not broadcast request: $e')),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('30-Second Voice Job Composer')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          FilledButton.icon(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(54),
              backgroundColor:
                  _recording ? Colors.redAccent : UstadTheme.emeraldDark,
            ),
            onPressed: _toggleRecord,
            icon: Icon(_recording ? Icons.stop_rounded : Icons.mic_rounded),
            label: Text(
              _recording
                  ? 'Stop Recording & Analyze Urdu Voice'
                  : 'Record 15s Urdu Voice Note',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _descCtrl,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Problem Description (English / Urdu / Roman Urdu)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _analyzing ? null : _runAiEstimator,
            icon: const Icon(Icons.auto_awesome_rounded),
            label: Text(_analyzing ? 'Estimating PKR...' : 'Estimate Fair PKR with Gemini'),
          ),
          if (_aiSummary != null) ...[
            const SizedBox(height: 8),
            Text(
              _aiSummary!,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: UstadTheme.emeraldDark,
              ),
            ),
          ],
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            children: TradeCategory.values
                .map(
                  (t) => ChoiceChip(
                    label: Text(t.labelEn),
                    selected: _trade == t,
                    onSelected: (_) => setState(() => _trade = t),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 16),
          Text(
            'Your Offer Price: ${formatPkr(_offerPkr)}',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          Slider(
            min: 400,
            max: 6000,
            divisions: 56,
            value: _offerPkr.toDouble().clamp(400, 6000),
            onChanged: (v) => setState(() => _offerPkr = (v / 100).round() * 100),
          ),
          TextField(
            controller: _addressCtrl,
            decoration: const InputDecoration(
              labelText: 'House / Street Landmark',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 54,
            child: FilledButton(
              onPressed: _submitting ? null : _submitJob,
              child: Text(
                _submitting
                    ? 'Broadcasting...'
                    : 'Broadcast to Nearby Verified Ustads',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
