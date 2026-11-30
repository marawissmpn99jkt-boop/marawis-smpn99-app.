import 'dart:async';
import 'dart:html' as html;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'dart:ui' show FontFeature;

/// A browser-only screen recorder for creating product demos of the Marawis app.
/// Recording starts only after the user presses the button and grants browser permission.
class RecordingModeOverlay extends StatefulWidget {
  const RecordingModeOverlay({super.key, required this.child});

  final Widget child;

  @override
  State<RecordingModeOverlay> createState() => _RecordingModeOverlayState();
}

class _RecordingModeOverlayState extends State<RecordingModeOverlay> {
  bool _panelOpen = false;
  bool _recording = false;
  bool _paused = false;
  bool _starting = false;
  String? _message;
  html.MediaStream? _stream;
  html.MediaRecorder? _recorder;
  final List<html.Blob> _chunks = <html.Blob>[];
  DateTime? _startedAt;
  Duration _elapsed = Duration.zero;
  Timer? _clock;

  String get _timeLabel {
    final seconds = _elapsed.inSeconds;
    final minutes = (seconds ~/ 60).toString().padLeft(2, '0');
    final remainder = (seconds % 60).toString().padLeft(2, '0');
    return '$minutes:$remainder';
  }

  Future<void> _startRecording() async {
    if (!kIsWeb || _starting || _recording) return;
    setState(() {
      _starting = true;
      _message = null;
    });
    try {
      // The browser owns the screen-sharing permission prompt. Nothing is captured
      // until the user explicitly chooses a tab, window, or screen.
      final dynamic devices = html.window.navigator.mediaDevices;
      if (devices == null) {
        throw StateError('Screen recording is not supported by this browser.');
      }
      _stream = await devices.getDisplayMedia(<String, dynamic>{
        'video': <String, dynamic>{'frameRate': 30},
        'audio': true,
      }) as html.MediaStream;
      _chunks.clear();
      _recorder = html.MediaRecorder(_stream!);
      final dynamic recorder = _recorder!;
      recorder.addEventListener('dataavailable', (dynamic event) {
        final data = event.data as html.Blob;
        if (data.size > 0) _chunks.add(data);
      });
      recorder.addEventListener('stop', (dynamic _) => _saveRecording());
      recorder.start(1000);
      _startedAt = DateTime.now();
      _elapsed = Duration.zero;
      _clock?.cancel();
      _clock = Timer.periodic(const Duration(seconds: 1), (_) {
        if (_startedAt != null && !_paused && mounted) {
          setState(() => _elapsed = DateTime.now().difference(_startedAt!));
        }
      });
      if (!mounted) return;
      setState(() {
        _recording = true;
        _paused = false;
        _message = 'Recording aktif. Gunakan browser untuk memilih tab atau layar.';
      });
    } catch (error) {
      _releaseStream();
      if (mounted) {
        setState(() {
          _message = 'Tidak dapat memulai rekaman. Pastikan browser mendukung screen sharing dan izin diberikan.';
        });
      }
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  void _pauseOrResume() {
    final recorder = _recorder;
    if (recorder == null || !_recording) return;
    if (_paused) {
      recorder.resume();
      _startedAt = DateTime.now().subtract(_elapsed);
    } else {
      recorder.pause();
      if (_startedAt != null) _elapsed = DateTime.now().difference(_startedAt!);
    }
    setState(() => _paused = !_paused);
  }

  void _stopRecording() {
    final recorder = _recorder;
    if (recorder == null || !_recording) return;
    _clock?.cancel();
    if (_startedAt != null && !_paused) {
      _elapsed = DateTime.now().difference(_startedAt!);
    }
    setState(() {
      _recording = false;
      _paused = false;
      _message = 'Menyiapkan file rekaman…';
    });
    recorder.stop();
    _releaseStream();
  }

  void _saveRecording() {
    if (_chunks.isEmpty) {
      if (mounted) setState(() => _message = 'Rekaman kosong. Coba rekam kembali.');
      return;
    }
    final blob = html.Blob(_chunks, 'video/webm');
    final url = html.Url.createObjectUrlFromBlob(blob);
    final anchor = html.AnchorElement(href: url)
      ..download = 'marawis-smpn99-demo-${DateTime.now().millisecondsSinceEpoch}.webm'
      ..style.display = 'none';
    html.document.body?.children.add(anchor);
    anchor.click();
    anchor.remove();
    Timer(const Duration(seconds: 2), () => html.Url.revokeObjectUrl(url));
    if (mounted) {
      setState(() => _message = 'Video berhasil disiapkan. Periksa folder Download perangkatmu.');
    }
    _recorder = null;
    _chunks.clear();
  }

  void _releaseStream() {
    final stream = _stream;
    if (stream != null) {
      for (final track in stream.getTracks()) {
        track.stop();
      }
    }
    _stream = null;
  }

  @override
  void dispose() {
    _clock?.cancel();
    if (_recording) {
      try {
        _recorder?.stop();
      } catch (_) {}
    }
    _releaseStream();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!kIsWeb) return widget.child;
    return Stack(
      children: [
        Positioned.fill(child: widget.child),
        Positioned(
          right: 16,
          bottom: 18,
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_panelOpen) _buildPanel(context),
                const SizedBox(height: 10),
                FloatingActionButton.extended(
                  heroTag: 'marawis-recording-mode',
                  onPressed: () => setState(() => _panelOpen = !_panelOpen),
                  backgroundColor: _recording ? const Color(0xFFB42332) : const Color(0xFF102A43),
                  foregroundColor: Colors.white,
                  icon: Icon(_recording ? Icons.fiber_manual_record : Icons.videocam_rounded),
                  label: Text(_recording ? 'REC  $_timeLabel' : 'Recording Mode'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPanel(BuildContext context) {
    return Material(
      elevation: 18,
      color: const Color(0xFF101D2C),
      borderRadius: BorderRadius.circular(22),
      child: Container(
        width: MediaQuery.sizeOf(context).width < 352 ? MediaQuery.sizeOf(context).width - 32 : 320,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0xFF2D526E)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const Icon(Icons.radio_button_checked, color: Color(0xFF52D6C7), size: 18),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text('SCREEN RECORDER', style: TextStyle(
                    color: Colors.white, fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 1.2,
                  )),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: () => setState(() => _panelOpen = false),
                  icon: const Icon(Icons.close, color: Colors.white70, size: 18),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Text(
              'Rekam demo website untuk video showcase. Pilih tab browser saat dialog izin muncul.',
              style: TextStyle(color: Color(0xFFB9C8D5), fontSize: 12, height: 1.5),
            ),
            const SizedBox(height: 16),
            if (_recording) ...[
              Row(
                children: [
                  Container(
                    width: 8, height: 8,
                    decoration: BoxDecoration(
                      color: _paused ? Colors.amber : const Color(0xFFFF5364),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(_paused ? 'PAUSED' : 'RECORDING', style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12,
                  )),
                  const Spacer(),
                  Text(_timeLabel, style: const TextStyle(
                    color: Colors.white, fontFeatures: [FontFeature.tabularFigures()],
                    fontWeight: FontWeight.w800,
                  )),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pauseOrResume,
                      icon: Icon(_paused ? Icons.play_arrow_rounded : Icons.pause_rounded),
                      label: Text(_paused ? 'Lanjutkan' : 'Pause'),
                      style: OutlinedButton.styleFrom(foregroundColor: Colors.white),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _stopRecording,
                      icon: const Icon(Icons.stop_rounded),
                      label: const Text('Stop & simpan'),
                      style: FilledButton.styleFrom(backgroundColor: const Color(0xFFB42332)),
                    ),
                  ),
                ],
              ),
            ] else
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _starting ? null : _startRecording,
                  icon: _starting
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.fiber_manual_record_rounded),
                  label: Text(_starting ? 'Menyiapkan…' : 'Mulai rekam layar'),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF1B8D83),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
            if (_message != null) ...[
              const SizedBox(height: 12),
              Text(_message!, style: const TextStyle(color: Color(0xFFB9D9D5), fontSize: 11, height: 1.45)),
            ],
            const SizedBox(height: 10),
            const Text(
              'Catatan: dukungan screen capture bergantung pada browser dan perangkat. Browser akan menampilkan dialog izin.',
              style: TextStyle(color: Color(0xFF8297A9), fontSize: 10, height: 1.45),
            ),
          ],
        ),
      ),
    );
  }
}
