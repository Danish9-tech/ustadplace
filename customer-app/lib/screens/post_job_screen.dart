import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import '../config/app_config.dart';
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
  final ImagePicker _picker = ImagePicker();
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
  Uint8List? _recordedAudioBytes;
  final List<Uint8List> _photoBytesList = [];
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
        _recordedAudioBytes = bytes;
        _recordedAudioBase64 = base64Encode(bytes);
        if (AppConfig.enableAiPriceEstimate) {
          await _runAiEstimator();
        }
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

  Future<void> _pickPhotos() async {
    try {
      final picked = await _picker.pickMultiImage(imageQuality: 75);
      if (picked.isEmpty) return;
      final loaded = <Uint8List>[];
      for (final file in picked.take(5 - _photoBytesList.length)) {
        loaded.add(await file.readAsBytes());
      }
      if (!mounted || loaded.isEmpty) return;
      setState(() => _photoBytesList.addAll(loaded));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not attach photo: $e')),
      );
    }
  }

  Future<void> _submitJob() async {
    if (_submitting) return;
    if (_descCtrl.text.trim().isEmpty && _recordedAudioBase64 == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Describe the repair or record Urdu voice note.')),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final stamp = DateTime.now().millisecondsSinceEpoch;
      String? voiceNoteUrl;
      if (_recordedAudioBytes != null && _recordedAudioBytes!.isNotEmpty) {
        voiceNoteUrl =
            await CustomerSupabaseService.instance.uploadJobMediaBytes(
          folder: 'jobs',
          filename: 'voice_$stamp.m4a',
          bytes: _recordedAudioBytes!,
          contentType: 'audio/mp4',
        );
      }

      final photoUrls = <String>[];
      for (int i = 0; i < _photoBytesList.length; i++) {
        final url = await CustomerSupabaseService.instance.uploadJobMediaBytes(
          folder: 'jobs',
          filename: 'photo_${stamp}_$i.jpg',
          bytes: _photoBytesList[i],
          contentType: 'image/jpeg',
        );
        if (url != null) photoUrls.add(url);
      }

      final onlineInTrade = await CustomerSupabaseService.instance
          .fetchVerifiedWorkers(trade: _trade.dbValue);
      final zeroOnline = onlineInTrade.isEmpty;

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
        voiceNoteUrl: voiceNoteUrl,
        photoUrls: photoUrls,
        zeroOnlineFlagged: zeroOnline,
      );

      if (!mounted) return;
      if (created != null) {
        if (zeroOnline) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              duration: Duration(seconds: 5),
              content: Text(
                'No technicians are online in this category right now. UstadPlace Admin has been alerted to arrange a verified technician for you.',
              ),
            ),
          );
        }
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
    Widget stepCard({
      required String step,
      required String title,
      String? subtitle,
      required Widget child,
    }) {
      return Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(16),
        decoration: UstadTheme.cardDecoration(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 24,
                  height: 24,
                  decoration: const BoxDecoration(
                    color: UstadTheme.brandInk,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      step,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        fontFeatures: UstadTheme.tabular,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: UstadTheme.brandInk,
                        ),
                      ),
                      if (subtitle != null)
                        Text(
                          subtitle,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: UstadTheme.slateMuted,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: UstadTheme.surfaceBg,
      appBar: AppBar(title: const Text('Post a Repair Request')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          stepCard(
            step: '1',
            title: 'Select Service Category',
            subtitle: 'Multiple online Ustads in this category will respond.',
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: TradeCategory.values
                  .map(
                    (t) => ChoiceChip(
                      label: Text(
                        t.labelEn,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: _trade == t
                              ? Colors.white
                              : UstadTheme.brandInk,
                        ),
                      ),
                      selectedColor: UstadTheme.brandInk,
                      checkmarkColor: UstadTheme.emerald,
                      selected: _trade == t,
                      onSelected: (_) => setState(() => _trade = t),
                    ),
                  )
                  .toList(),
            ),
          ),
          stepCard(
            step: '2',
            title: 'Explain Problem & Voice Note',
            subtitle: 'Speak in Urdu, Roman Urdu, or English — or type below.',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    backgroundColor: _recording
                        ? UstadTheme.crimson
                        : UstadTheme.brandTeal,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _toggleRecord,
                  icon: Icon(_recording ? Icons.stop_rounded : Icons.mic_rounded),
                  label: Text(
                    _recording
                        ? 'Recording… Tap to Stop & Attach Voice Note'
                        : 'Record Voice Note (Bol kar masla batayein)',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                if (_recordedAudioBytes != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: UstadTheme.onlineSoftBg,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: UstadTheme.emerald.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.graphic_eq_rounded,
                          color: UstadTheme.emeraldDark,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Voice note attached (${(_recordedAudioBytes!.length / 1024).toStringAsFixed(0)} KB)',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: UstadTheme.emeraldDark,
                              fontFeatures: UstadTheme.tabular,
                            ),
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: () => setState(() {
                            _recordedAudioBytes = null;
                            _recordedAudioBase64 = null;
                          }),
                          icon: const Icon(Icons.close_rounded, size: 18),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                TextField(
                  controller: _descCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Problem Description (English / Urdu / Roman Urdu)',
                    hintText: 'e.g. UPS inverter trips main breaker when battery starts…',
                  ),
                ),
                if (AppConfig.enableAiPriceEstimate) ...[
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: _analyzing ? null : _runAiEstimator,
                    icon: const Icon(Icons.auto_awesome_rounded),
                    label: Text(
                      _analyzing
                          ? 'Estimating PKR...'
                          : 'Estimate Fair PKR with Gemini',
                    ),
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
                ],
              ],
            ),
          ),
          stepCard(
            step: '3',
            title: 'Attach Photos (Optional)',
            subtitle: 'Clear photos help technicians send accurate quotes.',
            child: SizedBox(
              height: 82,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  if (_photoBytesList.length < 5)
                    InkWell(
                      onTap: _pickPhotos,
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        width: 98,
                        margin: const EdgeInsets.only(right: 10),
                        decoration: BoxDecoration(
                          color: UstadTheme.surfaceBg,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: UstadTheme.brandTeal.withValues(alpha: 0.45),
                          ),
                        ),
                        child: const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.add_a_photo_outlined,
                              size: 22,
                              color: UstadTheme.brandTeal,
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Add Photo',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: UstadTheme.brandTeal,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ...List.generate(_photoBytesList.length, (i) {
                    return Stack(
                      children: [
                        Container(
                          width: 82,
                          height: 82,
                          margin: const EdgeInsets.only(right: 10),
                          clipBehavior: Clip.antiAlias,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: UstadTheme.borderHairline),
                          ),
                          child: Image.memory(
                            _photoBytesList[i],
                            fit: BoxFit.cover,
                          ),
                        ),
                        Positioned(
                          top: 4,
                          right: 14,
                          child: InkWell(
                            onTap: () =>
                                setState(() => _photoBytesList.removeAt(i)),
                            child: Container(
                              padding: const EdgeInsets.all(3),
                              decoration: const BoxDecoration(
                                color: Colors.black54,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.close_rounded,
                                color: Colors.white,
                                size: 13,
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  }),
                ],
              ),
            ),
          ),
          stepCard(
            step: '4',
            title: 'Location & Budget',
            subtitle:
                'Exact address is hidden until you confirm a technician quotation.',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _addressCtrl,
                  decoration: const InputDecoration(
                    labelText: 'House / Street Landmark',
                    prefixIcon: Icon(Icons.location_on_outlined, size: 20),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Target Budget (Optional)',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: UstadTheme.slateMuted,
                      ),
                    ),
                    Text(
                      'PKR $_offerPkr',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: UstadTheme.brandInk,
                        fontFeatures: UstadTheme.tabular,
                      ),
                    ),
                  ],
                ),
                Slider(
                  min: 400,
                  max: 6000,
                  divisions: 56,
                  activeColor: UstadTheme.brandTeal,
                  value: _offerPkr.toDouble().clamp(400, 6000),
                  onChanged: (v) =>
                      setState(() => _offerPkr = (v / 100).round() * 100),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 54,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: UstadTheme.brandInk,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onPressed: _submitting ? null : _submitJob,
              icon: const Icon(Icons.send_rounded, size: 18),
              label: Text(
                _submitting
                    ? 'Sending to Online Ustads...'
                    : 'Find Online Technicians',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
