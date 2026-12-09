import 'dart:js_interop';
import 'dart:typed_data';
import 'dart:ui_web' as ui_web;
import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;
import '../theme/pro_theme.dart';

Future<Uint8List?> openLiveWebCameraDialog(
  BuildContext context, {
  required String title,
  bool frontCamera = false,
}) {
  return showDialog<Uint8List?>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _WebCameraDialog(
      title: title,
      frontCamera: frontCamera,
    ),
  );
}

class _WebCameraDialog extends StatefulWidget {
  final String title;
  final bool frontCamera;

  const _WebCameraDialog({
    required this.title,
    required this.frontCamera,
  });

  @override
  State<_WebCameraDialog> createState() => _WebCameraDialogState();
}

class _WebCameraDialogState extends State<_WebCameraDialog> {
  late final String _viewType;
  web.HTMLVideoElement? _video;
  web.MediaStream? _stream;
  bool _ready = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _viewType = 'ustad-pro-cam-${DateTime.now().microsecondsSinceEpoch}';
    ui_web.platformViewRegistry.registerViewFactory(
      _viewType,
      (int viewId, {Object? params}) {
        final v = web.HTMLVideoElement()
          ..autoplay = true
          ..muted = true
          ..playsInline = true
          ..style.width = '100%'
          ..style.height = '100%'
          ..style.objectFit = 'cover';
        if (widget.frontCamera) {
          v.style.transform = 'scaleX(-1)';
        }
        _video = v;
        if (_stream != null) {
          v.srcObject = _stream;
        }
        return v;
      },
    );
    _startCamera();
  }

  Future<void> _startCamera() async {
    try {
      web.MediaStream stream;
      try {
        stream = await web.window.navigator.mediaDevices
            .getUserMedia(
              web.MediaStreamConstraints(
                video: web.MediaTrackConstraints(
                  facingMode:
                      (widget.frontCamera ? 'user' : 'environment').toJS,
                ),
                audio: false.toJS,
              ),
            )
            .toDart;
      } catch (_) {
        stream = await web.window.navigator.mediaDevices
            .getUserMedia(
              web.MediaStreamConstraints(
                video: true.toJS,
                audio: false.toJS,
              ),
            )
            .toDart;
      }
      if (!mounted) {
        _stopStream(stream);
        return;
      }
      _stream = stream;
      if (_video != null) {
        _video!.srcObject = stream;
      }
      setState(() => _ready = true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error =
            'Camera access blocked or no webcam detected ($e). Allow camera permission or use Gallery upload.';
      });
    }
  }

  void _stopStream(web.MediaStream? s) {
    if (s == null) return;
    final tracks = s.getTracks().toDart;
    for (final t in tracks) {
      t.stop();
    }
  }

  @override
  void dispose() {
    _stopStream(_stream);
    super.dispose();
  }

  void _capture() {
    final v = _video;
    if (v == null || v.videoWidth == 0 || v.videoHeight == 0) return;
    final canvas = web.HTMLCanvasElement()
      ..width = v.videoWidth
      ..height = v.videoHeight;
    final ctx = canvas.getContext('2d') as web.CanvasRenderingContext2D?;
    if (ctx == null) return;
    ctx.drawImage(v, 0, 0);
    final dataUrl = canvas.toDataURL('image/jpeg', 0.85.toJS);
    final bytes = UriData.parse(dataUrl).contentAsBytes();
    _stopStream(_stream);
    _stream = null;
    Navigator.of(context).pop(bytes);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    widget.title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(null),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  height: 300,
                  width: double.infinity,
                  color: ProTheme.obsidian,
                  child: _error != null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text(
                              _error!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        )
                      : Stack(
                          fit: StackFit.expand,
                          children: [
                            HtmlElementView(viewType: _viewType),
                            if (!_ready)
                              const Center(
                                child: CircularProgressIndicator(
                                  color: ProTheme.emerald,
                                ),
                              ),
                          ],
                        ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(null),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: ProTheme.emeraldDark,
                        minimumSize: const Size.fromHeight(48),
                      ),
                      onPressed: _ready ? _capture : null,
                      icon: const Icon(Icons.camera_alt_rounded),
                      label: const Text(
                        'Capture Photo',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
