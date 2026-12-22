import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import '../models/pro_models.dart';
import '../services/pro_file_reader.dart';
import '../services/pro_supabase_service.dart';
import '../theme/pro_theme.dart';

class ProChatScreen extends StatefulWidget {
  final ProChatThread thread;
  final String peerName;
  final String jobTitle;
  final VoidCallback? onOpenQuote;

  const ProChatScreen({
    super.key,
    required this.thread,
    required this.peerName,
    required this.jobTitle,
    this.onOpenQuote,
  });

  @override
  State<ProChatScreen> createState() => _ProChatScreenState();
}

class _ProChatScreenState extends State<ProChatScreen> {
  final TextEditingController _textCtrl = TextEditingController();
  final AudioRecorder _recorder = AudioRecorder();
  final AudioPlayer _player = AudioPlayer();
  bool _recording = false;
  bool _sending = false;
  int _recordSec = 0;
  Timer? _recordTimer;
  String? _playingMessageId;
  bool _isPlaying = false;

  @override
  void initState() {
    super.initState();
    _player.onPlayerStateChanged.listen((state) {
      if (!mounted) return;
      setState(() {
        _isPlaying = state == PlayerState.playing;
        if (state == PlayerState.completed || state == PlayerState.stopped) {
          _playingMessageId = null;
        }
      });
    });
  }

  @override
  void dispose() {
    _recordTimer?.cancel();
    _textCtrl.dispose();
    _recorder.dispose();
    _player.dispose();
    super.dispose();
  }

  Future<void> _sendText() async {
    final text = _textCtrl.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    _textCtrl.clear();
    final res = await ProSupabaseService.instance.sendChatMessage(
      threadId: widget.thread.id,
      messageType: 'text',
      body: text,
    );
    if (!mounted) return;
    setState(() => _sending = false);
    if (!res.ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.error ?? 'Could not send message.')),
      );
    }
  }

  Future<void> _toggleVoiceRecord() async {
    if (_recording) {
      _recordTimer?.cancel();
      final duration = _recordSec;
      final path = await _recorder.stop();
      setState(() {
        _recording = false;
        _recordSec = 0;
      });
      if (path == null) return;

      setState(() => _sending = true);
      try {
        final bytes = await readRecordedAudioBytes(path);
        final stamp = DateTime.now().millisecondsSinceEpoch;
        final voiceUrl = await ProSupabaseService.instance.uploadJobMediaBytes(
          folder: 'chat',
          filename: '${widget.thread.id}_$stamp.m4a',
          bytes: bytes,
          contentType: 'audio/mp4',
        );
        final res = await ProSupabaseService.instance.sendChatMessage(
          threadId: widget.thread.id,
          messageType: 'voice',
          body: 'Voice note (${duration}s)',
          voiceNoteUrl: voiceUrl,
          durationSec: duration,
        );
        if (!mounted) return;
        if (!res.ok) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(res.error ?? 'Could not send voice note.')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Voice upload failed: $e')),
          );
        }
      } finally {
        if (mounted) setState(() => _sending = false);
      }
      return;
    }

    if (await _recorder.hasPermission()) {
      final outPath = kIsWeb
          ? ''
          : '${(await getTemporaryDirectory()).path}/pro_chat_${DateTime.now().millisecondsSinceEpoch}.m4a';
      await _recorder.start(const RecordConfig(), path: outPath);
      setState(() {
        _recording = true;
        _recordSec = 0;
      });
      _recordTimer?.cancel();
      _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() => _recordSec += 1);
      });
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Microphone permission required.')),
      );
    }
  }

  Future<void> _togglePlayVoice(ProChatMessage msg) async {
    if (_playingMessageId == msg.id && _isPlaying) {
      await _player.pause();
      return;
    }
    final signed = await ProSupabaseService.instance
        .resolveJobMediaUrl(msg.voiceNoteUrl);
    if (signed == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Voice note preview unavailable.')),
        );
      }
      return;
    }
    setState(() => _playingMessageId = msg.id);
    await _player.stop();
    await _player.play(UrlSource(signed));
  }

  @override
  Widget build(BuildContext context) {
    final myUid = ProSupabaseService.instance.currentUserId;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.peerName,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            Text(
              widget.jobTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, color: Colors.black54),
            ),
          ],
        ),
        actions: [
          if (widget.onOpenQuote != null)
            TextButton.icon(
              onPressed: () {
                Navigator.of(context).pop();
                widget.onOpenQuote!();
              },
              icon: const Icon(Icons.receipt_long_rounded, size: 16),
              label: const Text(
                'Send Quote',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            color: ProTheme.emerald.withValues(alpha: 0.1),
            child: const Row(
              children: [
                Icon(Icons.lock_outline_rounded,
                    size: 14, color: ProTheme.emeraldDark),
                SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Private chat with homeowner · Ask diagnostic questions & send a structured quote.',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: ProTheme.emeraldDark,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<List<ProChatMessage>>(
              stream: ProSupabaseService.instance
                  .watchChatMessages(widget.thread.id),
              builder: (context, snap) {
                final messages = snap.data ?? const [];
                if (messages.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Start with a quick greeting or voice note to confirm the repair details.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          color: ProTheme.inkMuted,
                        ),
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(14),
                  itemCount: messages.length,
                  itemBuilder: (ctx, i) {
                    final m = messages[i];
                    final isMine = m.senderId == myUid;
                    final isVoice = m.messageType == 'voice';
                    final isThisPlaying =
                        _playingMessageId == m.id && _isPlaying;

                    return Align(
                      alignment: isMine
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        constraints: const BoxConstraints(maxWidth: 280),
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: isMine
                              ? ProTheme.brandInk
                              : Theme.of(context).cardColor,
                          borderRadius: BorderRadius.only(
                            topLeft: const Radius.circular(18),
                            topRight: const Radius.circular(18),
                            bottomLeft: Radius.circular(isMine ? 18 : 4),
                            bottomRight: Radius.circular(isMine ? 4 : 18),
                          ),
                          border: isMine
                              ? null
                              : Border.all(color: ProTheme.borderHairline),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x0A0F172A),
                              blurRadius: 8,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        child: isVoice
                            ? Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    onPressed: () => _togglePlayVoice(m),
                                    icon: Icon(
                                      isThisPlaying
                                          ? Icons.pause_circle_filled_rounded
                                          : Icons.play_circle_filled_rounded,
                                      color: isMine
                                          ? ProTheme.emerald
                                          : ProTheme.emeraldDark,
                                      size: 30,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: List.generate(
                                          12,
                                          (bar) => Container(
                                            width: 3,
                                            height: (bar % 3 == 0 ? 18 : bar % 2 == 0 ? 12 : 8)
                                                .toDouble(),
                                            margin: const EdgeInsets.only(
                                                right: 2.5),
                                            decoration: BoxDecoration(
                                              color: isMine
                                                  ? (isThisPlaying
                                                      ? ProTheme.emerald
                                                      : Colors.white70)
                                                  : ProTheme.emeraldDark,
                                              borderRadius:
                                                  BorderRadius.circular(99),
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Voice · ${m.durationSec ?? 0}s',
                                        style: TextStyle(
                                          fontSize: 10,
                                          color: isMine
                                              ? Colors.white70
                                              : ProTheme.inkMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              )
                            : Text(
                                m.body ?? '',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: isMine
                                      ? Colors.white
                                      : ProTheme.inkPrimary,
                                ),
                              ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
              ),
              child: Row(
                children: [
                  IconButton.filled(
                    style: IconButton.styleFrom(
                      backgroundColor:
                          _recording ? ProTheme.crimson : ProTheme.emeraldDark,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: _sending ? null : _toggleVoiceRecord,
                    icon: Icon(
                      _recording ? Icons.stop_rounded : Icons.mic_rounded,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _recording
                        ? Text(
                            'Recording voice note... ${_recordSec}s',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: ProTheme.crimson,
                            ),
                          )
                        : TextField(
                            controller: _textCtrl,
                            textInputAction: TextInputAction.send,
                            onSubmitted: (_) => _sendText(),
                            decoration: InputDecoration(
                              hintText: 'Write message...',
                              filled: true,
                              fillColor: const Color(0xFFF1F5F9),
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(999),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                  ),
                  if (!_recording) ...[
                    const SizedBox(width: 8),
                    IconButton.filled(
                      style: IconButton.styleFrom(
                        backgroundColor: ProTheme.obsidian,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: _sending ? null : _sendText,
                      icon: const Icon(Icons.send_rounded, size: 18),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
