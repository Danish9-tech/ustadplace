import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import '../models/marketplace_models.dart';
import '../services/file_reader.dart';
import '../services/supabase_service.dart';
import '../theme/ustad_theme.dart';

class JobChatScreen extends StatefulWidget {
  final ChatThread thread;
  final String peerName;
  final String jobTitle;

  const JobChatScreen({
    super.key,
    required this.thread,
    required this.peerName,
    required this.jobTitle,
  });

  @override
  State<JobChatScreen> createState() => _JobChatScreenState();
}

class _JobChatScreenState extends State<JobChatScreen> {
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
    final res = await CustomerSupabaseService.instance.sendChatMessage(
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
        final voiceUrl =
            await CustomerSupabaseService.instance.uploadJobMediaBytes(
          folder: 'chat',
          filename: '${widget.thread.id}_$stamp.m4a',
          bytes: bytes,
          contentType: 'audio/mp4',
        );
        final res = await CustomerSupabaseService.instance.sendChatMessage(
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
          : '${(await getTemporaryDirectory()).path}/chat_${DateTime.now().millisecondsSinceEpoch}.m4a';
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

  Future<void> _togglePlayVoice(ChatMessage msg) async {
    if (_playingMessageId == msg.id && _isPlaying) {
      await _player.pause();
      return;
    }
    final signed = await CustomerSupabaseService.instance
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
    final myUid = CustomerSupabaseService.instance.currentUserId;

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
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            color: const Color(0xFFECFDF5),
            child: const Row(
              children: [
                Icon(Icons.lock_outline_rounded,
                    size: 14, color: UstadTheme.emeraldDark),
                SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Private chat for this booking · Only you and this Ustad can see these messages.',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: UstadTheme.emeraldDark,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<List<ChatMessage>>(
              stream: CustomerSupabaseService.instance
                  .watchChatMessages(widget.thread.id),
              builder: (context, snap) {
                final messages = snap.data ?? const [];
                if (messages.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Explain the issue or send a quick voice note to discuss pricing before confirming.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          color: Color(0xFF64748B),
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
                              ? UstadTheme.brandInk
                              : UstadTheme.surfaceCard,
                          borderRadius: BorderRadius.only(
                            topLeft: const Radius.circular(18),
                            topRight: const Radius.circular(18),
                            bottomLeft: Radius.circular(isMine ? 18 : 4),
                            bottomRight: Radius.circular(isMine ? 4 : 18),
                          ),
                          border: isMine
                              ? null
                              : Border.all(color: UstadTheme.borderHairline),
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
                                          ? UstadTheme.emerald
                                          : const Color(0xFF0D9488),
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
                                                      ? UstadTheme.emerald
                                                      : Colors.white70)
                                                  : const Color(0xFF0D9488),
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
                                              : const Color(0xFF64748B),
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
                                      : const Color(0xFF0F172A),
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
                      backgroundColor: _recording
                          ? UstadTheme.crimson
                          : const Color(0xFF0D9488),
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
                            'Recording voice note... ${_recordSec}s (tap stop to send)',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: UstadTheme.crimson,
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
                        backgroundColor: const Color(0xFF0F172A),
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
