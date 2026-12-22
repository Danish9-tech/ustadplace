import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../config/pro_config.dart';
import '../models/pro_models.dart';
import '../services/live_camera_capture.dart';
import '../services/pro_supabase_service.dart';
import '../theme/pro_theme.dart';

class ProKycScreen extends StatefulWidget {
  final ProWorkerProfile worker;
  final bool isUrdu;
  final VoidCallback onSubmitted;

  const ProKycScreen({
    super.key,
    required this.worker,
    required this.isUrdu,
    required this.onSubmitted,
  });

  @override
  State<ProKycScreen> createState() => _ProKycScreenState();
}

class _ProKycScreenState extends State<ProKycScreen> {
  final ImagePicker _picker = ImagePicker();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _cnicCtrl;
  late final TextEditingController _rateCtrl;
  late final TextEditingController _expCtrl;
  late final TextEditingController _bioCtrl;

  late String _trade;
  late String _zoneId;
  Uint8List? _frontBytes;
  Uint8List? _backBytes;
  Uint8List? _selfieBytes;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.worker.fullName);
    _phoneCtrl = TextEditingController(text: widget.worker.phone);
    final cnic = widget.worker.cnicNumber;
    _cnicCtrl = TextEditingController(
      text: (cnic.startsWith('PENDING-') || cnic.isEmpty) ? '' : cnic,
    );
    _rateCtrl =
        TextEditingController(text: widget.worker.startingRatePkr.toString());
    _expCtrl =
        TextEditingController(text: widget.worker.experienceYears.toString());
    final bio = widget.worker.bioEn;
    _bioCtrl = TextEditingController(
      text: (bio.contains('Complete CNIC Photo Check') || bio.isEmpty) ? '' : bio,
    );
    _trade = widget.worker.trade;
    _zoneId = widget.worker.neighborhoodId;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _cnicCtrl.dispose();
    _rateCtrl.dispose();
    _expCtrl.dispose();
    _bioCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(String kind, ImageSource source) async {
    Uint8List? bytes;
    if (kIsWeb && source == ImageSource.camera) {
      bytes = await openLiveWebCameraDialog(
        context,
        title: kind == 'selfie'
            ? 'Live Selfie Camera'
            : (kind == 'front' ? 'CNIC Front Camera' : 'CNIC Back Camera'),
        frontCamera: kind == 'selfie',
      );
    } else {
      final file = await _picker.pickImage(
        source: source,
        preferredCameraDevice:
            kind == 'selfie' ? CameraDevice.front : CameraDevice.rear,
        imageQuality: 80,
        maxWidth: 1400,
      );
      if (file != null) {
        bytes = await file.readAsBytes();
      }
    }
    if (bytes == null || !mounted) return;
    setState(() {
      if (kind == 'front') _frontBytes = bytes;
      if (kind == 'back') _backBytes = bytes;
      if (kind == 'selfie') _selfieBytes = bytes;
    });
  }

  Future<void> _submit() async {
    if (_cnicCtrl.text.replaceAll(RegExp(r'\D'), '').length != 13) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter a valid 13-digit CNIC (e.g. 42101-7482910-1).'),
        ),
      );
      return;
    }
    if (_bioCtrl.text.trim().isEmpty || _bioCtrl.text.trim().toLowerCase() == 'verified-on-file') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter your tools & specialties bio.'),
        ),
      );
      return;
    }
    final bool hasFront = _frontBytes != null ||
        (widget.worker.cnicFrontUrl != null &&
            widget.worker.cnicFrontUrl!.isNotEmpty &&
            widget.worker.cnicFrontUrl != 'verified-on-file');
    if (!hasFront) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('CNIC Front photo is required.'),
        ),
      );
      return;
    }

    final bool hasBack = _backBytes != null ||
        (widget.worker.cnicBackUrl != null &&
            widget.worker.cnicBackUrl!.isNotEmpty &&
            widget.worker.cnicBackUrl != 'verified-on-file');
    if (!hasBack) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('CNIC Back photo is required.'),
        ),
      );
      return;
    }

    final bool hasSelfie = _selfieBytes != null ||
        (widget.worker.selfieUrl != null &&
            widget.worker.selfieUrl!.isNotEmpty &&
            widget.worker.selfieUrl != 'verified-on-file');
    if (!hasSelfie) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Live Selfie photo is required.'),
        ),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      String? frontUrl = (widget.worker.cnicFrontUrl == 'verified-on-file' ||
              (widget.worker.cnicFrontUrl?.isEmpty ?? true))
          ? null
          : widget.worker.cnicFrontUrl;
      String? backUrl = (widget.worker.cnicBackUrl == 'verified-on-file' ||
              (widget.worker.cnicBackUrl?.isEmpty ?? true))
          ? null
          : widget.worker.cnicBackUrl;
      String? selfieUrl = (widget.worker.selfieUrl == 'verified-on-file' ||
              (widget.worker.selfieUrl?.isEmpty ?? true))
          ? null
          : widget.worker.selfieUrl;

      if (_frontBytes != null) {
        frontUrl = await ProSupabaseService.instance
                .uploadKycImage(kind: 'cnic_front', bytes: _frontBytes!) ??
            frontUrl;
      }
      if (_backBytes != null) {
        backUrl = await ProSupabaseService.instance
                .uploadKycImage(kind: 'cnic_back', bytes: _backBytes!) ??
            backUrl;
      }
      if (_selfieBytes != null) {
        selfieUrl = await ProSupabaseService.instance
                .uploadKycImage(kind: 'selfie', bytes: _selfieBytes!) ??
            selfieUrl;
      }

      if (frontUrl == null || backUrl == null || selfieUrl == null) {
        if (!mounted) return;
        setState(() => _submitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'Photo upload failed. Check your connection and try again.'),
          ),
        );
        return;
      }

      final res = await ProSupabaseService.instance.submitKycOnboarding(
        fullName: _nameCtrl.text,
        phone: _phoneCtrl.text,
        trade: _trade,
        cnicNumber: _cnicCtrl.text,
        neighborhoodId: _zoneId,
        experienceYears: int.tryParse(_expCtrl.text) ?? 2,
        startingRatePkr: int.tryParse(_rateCtrl.text) ?? 700,
        bioEn: _bioCtrl.text,
        cnicFrontUrl: frontUrl,
        cnicBackUrl: backUrl,
        selfieUrl: selfieUrl,
      );

      if (!mounted) return;
      if (!res.ok) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(res.error ?? 'Could not submit KYC.')),
        );
        return;
      }
      widget.onSubmitted();
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ProSupabaseService.instance.isDemoMode
                ? 'Photo Check verified in Sandbox!'
                : 'KYC submitted for Admin Verification.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isUrdu = widget.isUrdu;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          isUrdu ? 'شناختی کارڈ اور فوٹو چیک' : 'Photo Check & CNIC KYC',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: widget.worker.kycStatus == 'verified'
                  ? ProTheme.emerald.withValues(alpha: 0.14)
                  : ProTheme.amber.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Icon(
                  widget.worker.kycStatus == 'verified'
                      ? Icons.verified_user_rounded
                      : Icons.pending_actions_rounded,
                  color: widget.worker.kycStatus == 'verified'
                      ? ProTheme.emeraldDark
                      : ProTheme.amber,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    widget.worker.kycStatus == 'verified'
                        ? (isUrdu
                            ? 'آپ کا اکاؤنٹ CNIC تصدیق شدہ ہے'
                            : 'Verified Partner — Ready for instant repair dispatch.')
                        : (isUrdu
                            ? 'آن لائن آرڈرز کے لیے شناختی کارڈ اور سیلفی اپ لوڈ کریں'
                            : 'Complete CNIC & live selfie photo check to unlock priority dispatch.'),
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            '1. Camera / Photo Check',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _PhotoTile(
                label: 'CNIC Front',
                localBytes: _frontBytes,
                hasRemote: (widget.worker.cnicFrontUrl ?? '').isNotEmpty,
                onPick: () => _pickPhoto('front', ImageSource.gallery),
                onCamera: () => _pickPhoto('front', ImageSource.camera),
              ),
              const SizedBox(width: 10),
              _PhotoTile(
                label: 'CNIC Back',
                localBytes: _backBytes,
                hasRemote: (widget.worker.cnicBackUrl ?? '').isNotEmpty,
                onPick: () => _pickPhoto('back', ImageSource.gallery),
                onCamera: () => _pickPhoto('back', ImageSource.camera),
              ),
              const SizedBox(width: 10),
              _PhotoTile(
                label: 'Live Selfie',
                localBytes: _selfieBytes,
                hasRemote: (widget.worker.selfieUrl ?? '').isNotEmpty,
                onPick: () => _pickPhoto('selfie', ImageSource.gallery),
                onCamera: () => _pickPhoto('selfie', ImageSource.camera),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Text(
            '2. Trade & CNIC Details',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _nameCtrl,
            decoration: const InputDecoration(
              labelText: 'Full Name (as on CNIC)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _cnicCtrl,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9-]')),
              LengthLimitingTextInputFormatter(15),
            ],
            decoration: const InputDecoration(
              labelText: 'CNIC Number (e.g. 42101-7482910-1)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: ProConfig.trades.any((t) => t.id == _trade)
                ? _trade
                : ProConfig.trades.first.id,
            decoration: const InputDecoration(
              labelText: 'Primary Service Trade',
              border: OutlineInputBorder(),
            ),
            items: ProConfig.trades
                .map(
                  (t) => DropdownMenuItem(
                    value: t.id,
                    child: Text('${t.labelEn} · ${t.labelUr}'),
                  ),
                )
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => _trade = v);
            },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: ProConfig.pilotZones.any((z) => z.id == _zoneId)
                ? _zoneId
                : ProConfig.pilotZones.first.id,
            decoration: const InputDecoration(
              labelText: 'Primary Pilot Sector',
              border: OutlineInputBorder(),
            ),
            items: ProConfig.pilotZones
                .map(
                  (z) => DropdownMenuItem(
                    value: z.id,
                    child: Text(isUrdu ? z.nameUr : z.nameEn),
                  ),
                )
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => _zoneId = v);
            },
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _rateCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(6),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Base Rate (PKR)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _expCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(2),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Experience (Yrs)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _bioCtrl,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Tools & Specialties Bio',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 54,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: ProTheme.emeraldDark,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
              onPressed: _submitting ? null : _submit,
              icon: const Icon(Icons.verified_rounded),
              label: Text(
                _submitting ? 'Submitting Photos...' : 'Submit Photo Check & Save',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PhotoTile extends StatelessWidget {
  final String label;
  final Uint8List? localBytes;
  final bool hasRemote;
  final VoidCallback onPick;
  final VoidCallback onCamera;

  const _PhotoTile({
    required this.label,
    required this.localBytes,
    required this.hasRemote,
    required this.onPick,
    required this.onCamera,
  });

  @override
  Widget build(BuildContext context) {
    final ready = localBytes != null || hasRemote;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: ready
              ? ProTheme.emerald.withValues(alpha: 0.1)
              : ProTheme.mutedSurface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: ready ? ProTheme.emeraldDark : Colors.transparent,
          ),
        ),
        child: Column(
          children: [
            if (localBytes != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.memory(
                  localBytes!,
                  height: 54,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              )
            else
              Icon(
                ready ? Icons.check_circle_rounded : Icons.add_a_photo_rounded,
                size: 30,
                color: ready ? ProTheme.emeraldDark : ProTheme.inkMuted,
              ),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 4,
              runSpacing: 2,
              children: [
                Tooltip(
                  message: 'Take $label photo',
                  child: InkWell(
                    onTap: onCamera,
                    borderRadius: BorderRadius.circular(8),
                    child: const Padding(
                      padding: EdgeInsets.all(10),
                      child: Icon(Icons.camera_alt_rounded, size: 20),
                    ),
                  ),
                ),
                Tooltip(
                  message: 'Choose $label photo',
                  child: InkWell(
                    onTap: onPick,
                    borderRadius: BorderRadius.circular(8),
                    child: const Padding(
                      padding: EdgeInsets.all(10),
                      child: Icon(Icons.photo_library_rounded, size: 20),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
