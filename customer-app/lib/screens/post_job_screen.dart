import 'dart:async';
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
import 'technician_selection_screen.dart';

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
  String _schedule = 'Right now';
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
    _loadSavedHomeAddress();
  }

  Future<void> _loadSavedHomeAddress() async {
    final profile =
        await CustomerSupabaseService.instance.fetchMyCustomerProfile();
    final saved = profile?.homeAddress.trim() ?? '';
    if (!mounted || saved.isEmpty) return;
    if (_addressCtrl.text.trim().isEmpty ||
        _addressCtrl.text.trim() == 'Near main road') {
      setState(() => _addressCtrl.text = saved);
    }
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
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            const Text(
              'Add Photo',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            ListTile(
              leading: const Icon(Icons.camera_alt_rounded, color: UstadTheme.brandTeal),
              title: const Text('Take Photo (Camera)'),
              onTap: () => Navigator.of(ctx).pop(ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_rounded, color: UstadTheme.brandTeal),
              title: const Text('Choose from Gallery'),
              onTap: () => Navigator.of(ctx).pop(ImageSource.gallery),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );

    if (source == null) return;

    try {
      if (source == ImageSource.camera) {
        final picked = await _picker.pickImage(
          source: ImageSource.camera,
          imageQuality: 75,
          maxWidth: 1200,
        );
        if (picked == null) return;
        final bytes = await picked.readAsBytes();
        if (!mounted) return;
        setState(() => _photoBytesList.add(bytes));
      } else {
        final picked = await _picker.pickMultiImage(imageQuality: 75, maxWidth: 1200);
        if (picked.isEmpty) return;
        final loaded = <Uint8List>[];
        for (final file in picked.take(5 - _photoBytesList.length)) {
          loaded.add(await file.readAsBytes());
        }
        if (!mounted || loaded.isEmpty) return;
        setState(() => _photoBytesList.addAll(loaded));
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not attach photo: $e')),
      );
    }
  }

  void _openCategoryPicker() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: TradeCategory.values
                .map(
                  (t) => ChoiceChip(
                    label: Text(t.labelEn),
                    selected: _trade == t,
                    onSelected: (_) {
                      setState(() => _trade = t);
                      Navigator.of(ctx).pop();
                    },
                  ),
                )
                .toList(),
          ),
        ),
      ),
    );
  }

  Future<void> _submitJob() async {
    if (_submitting) return;
    if (_descCtrl.text.trim().isEmpty && _recordedAudioBase64 == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Describe the repair or record Urdu voice note.'),
        ),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final stamp = DateTime.now().millisecondsSinceEpoch;
      String? voiceNoteUrl;

      // Prepare upload tasks
      final uploadTasks = <Future<dynamic>>[];

      if (_recordedAudioBytes != null && _recordedAudioBytes!.isNotEmpty) {
        uploadTasks.add(
          CustomerSupabaseService.instance.uploadJobMediaBytes(
            folder: 'jobs',
            filename: 'voice_$stamp.m4a',
            bytes: _recordedAudioBytes!,
            contentType: 'audio/mp4',
          ).then((url) => voiceNoteUrl = url),
        );
      }

      final photoUrls = List<String?>.filled(_photoBytesList.length, null);
      for (int i = 0; i < _photoBytesList.length; i++) {
        uploadTasks.add(
          CustomerSupabaseService.instance.uploadJobMediaBytes(
            folder: 'jobs',
            filename: 'photo_${stamp}_$i.jpg',
            bytes: _photoBytesList[i],
            contentType: 'image/jpeg',
          ).then((url) => photoUrls[i] = url),
        );
      }

      // Execute uploads in parallel with a timeout
      if (uploadTasks.isNotEmpty) {
        await Future.wait(uploadTasks).timeout(
          const Duration(seconds: 30),
          onTimeout: () => throw TimeoutException('Upload timed out. Check your internet.'),
        );
      }

      final cleanPhotoUrls = photoUrls.whereType<String>().toList();

      final onlineInTrade = await CustomerSupabaseService.instance
          .fetchVerifiedWorkers(trade: _trade.dbValue)
          .timeout(
            const Duration(seconds: 6),
            onTimeout: () => const <WorkerProfile>[],
          );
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
        offerPricePkr: null,
        directWorkerId: widget.directWorkerId,
        voiceNoteUrl: voiceNoteUrl,
        photoUrls: cleanPhotoUrls,
        zeroOnlineFlagged: zeroOnline,
      ).timeout(
        const Duration(seconds: 15),
        onTimeout: () => throw TimeoutException('Job submission timed out.'),
      );

      if (!mounted) return;
      if (created != null) {
        FocusScope.of(context).unfocus();
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => TechnicianSelectionScreen(job: created),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please sign in first to broadcast live jobs.'),
          ),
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
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(title: const Text('New repair request')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
            children: [
              // Category Pill + Change
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: UstadTheme.cardDecoration(elevated: false, color: Theme.of(context).cardColor, borderColor: Theme.of(context).colorScheme.outlineVariant),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: UstadTheme.brandTealSoft,
                        borderRadius:
                            BorderRadius.circular(UstadTheme.pillRadius),
                      ),
                      child: Text(
                        _trade.labelEn,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: UstadTheme.brandTeal,
                        ),
                      ),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: _openCategoryPicker,
                      child: const Text('Change'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Problem Description Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: UstadTheme.cardDecoration(elevated: false, color: Theme.of(context).cardColor, borderColor: Theme.of(context).colorScheme.outlineVariant),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'What is the problem?',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _descCtrl,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        hintText:
                            'Describe the issue in Urdu, Roman Urdu, or English…',
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: UstadTheme.brandTeal.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.handshake_outlined,
                            size: 18,
                            color: UstadTheme.brandTeal,
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'No advance price needed — agree on price after inspection.',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: UstadTheme.brandTeal,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Voice Note Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: UstadTheme.cardDecoration(elevated: false, color: Theme.of(context).cardColor, borderColor: Theme.of(context).colorScheme.outlineVariant),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        SizedBox(
                          width: 48,
                          height: 48,
                          child: IconButton.filled(
                            style: IconButton.styleFrom(
                              backgroundColor: _recording
                                  ? UstadTheme.crimson
                                  : UstadTheme.brandTeal,
                              foregroundColor: Colors.white,
                            ),
                            onPressed: _toggleRecord,
                            icon: Icon(
                              _recording
                                  ? Icons.stop_rounded
                                  : Icons.mic_rounded,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _recording
                                    ? 'Recording… Tap stop to attach'
                                    : 'Say it out loud اردو',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const Text(
                                'Tap the mic, speak in Urdu or English',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: UstadTheme.slateMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: List.generate(
                        24,
                        (i) => Expanded(
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 1.5),
                            height: ((i % 4 == 0)
                                    ? 20
                                    : (i % 2 == 0)
                                        ? 12
                                        : 7)
                                .toDouble(),
                            decoration: BoxDecoration(
                              color: _recording
                                  ? UstadTheme.crimson
                                  : (_recordedAudioBytes != null
                                      ? UstadTheme.emerald
                                      : UstadTheme.borderHairline),
                              borderRadius: BorderRadius.circular(99),
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (_recordedAudioBytes != null) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          const Icon(Icons.check_circle_rounded,
                              size: 16, color: UstadTheme.emeraldDark),
                          const SizedBox(width: 6),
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
                          TextButton(
                            onPressed: () => setState(() {
                              _recordedAudioBytes = null;
                              _recordedAudioBase64 = null;
                            }),
                            child: const Text('Remove'),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Photos Strip
              Container(
                padding: const EdgeInsets.all(16),
                decoration: UstadTheme.cardDecoration(elevated: false, color: Theme.of(context).cardColor, borderColor: Theme.of(context).colorScheme.outlineVariant),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Photos or a short video',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 82,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          if (_photoBytesList.length < 5)
                            InkWell(
                              onTap: _pickPhotos,
                              borderRadius: BorderRadius.circular(14),
                              child: Container(
                                width: 96,
                                margin: const EdgeInsets.only(right: 10),
                                decoration: BoxDecoration(
                                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: UstadTheme.brandTeal
                                        .withValues(alpha: 0.45),
                                  ),
                                ),
                                child: const Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.add_a_photo_outlined,
                                        color: UstadTheme.brandTeal),
                                    SizedBox(height: 4),
                                    Text(
                                      'Add photo',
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
                                    border: Border.all(
                                        color: UstadTheme.borderHairline),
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
                                    onTap: () => setState(
                                        () => _photoBytesList.removeAt(i)),
                                    child: Container(
                                      padding: const EdgeInsets.all(3),
                                      decoration: const BoxDecoration(
                                        color: Colors.black54,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(Icons.close_rounded,
                                          size: 13, color: Colors.white),
                                    ),
                                  ),
                                ),
                              ],
                            );
                          }),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Schedule Chips
              Container(
                padding: const EdgeInsets.all(16),
                decoration: UstadTheme.cardDecoration(elevated: false, color: Theme.of(context).cardColor, borderColor: Theme.of(context).colorScheme.outlineVariant),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'When do you need help?',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        'Right now',
                        'Today',
                        'Tomorrow',
                        'Pick time',
                      ].map((slot) {
                        final selected = _schedule == slot;
                        return ChoiceChip(
                          label: Text(slot),
                          selected: selected,
                          selectedColor: Theme.of(context).colorScheme.primary,
                          backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                          labelStyle: TextStyle(
                            color: selected
                                ? Theme.of(context).colorScheme.onPrimary
                                : Theme.of(context).colorScheme.onSurface,
                            fontWeight: FontWeight.w700,
                          ),
                          onSelected: (_) => setState(() => _schedule = slot),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Location Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: UstadTheme.cardDecoration(elevated: false, color: Theme.of(context).cardColor, borderColor: Theme.of(context).colorScheme.outlineVariant),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.location_on_rounded,
                            color: UstadTheme.brandTeal, size: 18),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            formatZoneLabel(widget.zoneId),
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: UstadTheme.brandTealSoft,
                            borderRadius:
                                BorderRadius.circular(UstadTheme.pillRadius),
                          ),
                          child: const Text(
                            'GPS',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: UstadTheme.brandTeal,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _addressCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Flat, street or landmark',
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Row(
                      children: [
                        Icon(Icons.lock_outline_rounded,
                            size: 14, color: UstadTheme.slateMuted),
                        SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            'Your phone number stays hidden until you accept a quote.',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: UstadTheme.slateMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              SizedBox(
                height: 54,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: UstadTheme.brandTeal,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _submitting ? null : _submitJob,
                  child: Text(
                    _submitting ? 'Posting...' : 'Post request →',
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Free to post · Verified pros reply within minutes.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: UstadTheme.slateMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
