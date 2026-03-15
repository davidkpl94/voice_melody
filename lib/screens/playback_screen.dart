import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import '../models/correction_mode.dart';
import '../models/detected_note.dart';
import '../models/instrument.dart';
import '../models/melody.dart';
import '../services/midi_player.dart';

class PlaybackScreen extends StatefulWidget {
  final Melody melody;
  final Instrument instrument;
  final CorrectionMode correctionMode;
  final String recordingPath;

  const PlaybackScreen({
    super.key,
    required this.melody,
    required this.instrument,
    required this.correctionMode,
    required this.recordingPath,
  });

  @override
  State<PlaybackScreen> createState() => _PlaybackScreenState();
}

class _PlaybackScreenState extends State<PlaybackScreen> {
  final _midiPlayer = MidiPlayerService();
  final _audioPlayer = AudioPlayer();

  bool _loadingSoundfont = true;
  bool _playingOriginal = false;
  bool _playingInstrumental = false;

  @override
  void initState() {
    super.initState();
    _initMidi();
  }

  Future<void> _initMidi() async {
    try {
      await _midiPlayer.loadSoundfont(instrument: widget.instrument);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load soundfont: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _loadingSoundfont = false);
    }
  }

  Future<void> _playOriginal() async {
    if (_playingOriginal) {
      await _audioPlayer.stop();
      setState(() => _playingOriginal = false);
      return;
    }
    setState(() => _playingOriginal = true);
    try {
      await _audioPlayer.setFilePath(widget.recordingPath);
      await _audioPlayer.play();
    } finally {
      if (mounted) setState(() => _playingOriginal = false);
    }
  }

  Future<void> _playInstrumental() async {
    if (_playingInstrumental) {
      await _midiPlayer.stop();
      setState(() => _playingInstrumental = false);
      return;
    }
    setState(() => _playingInstrumental = true);
    try {
      await _midiPlayer.playMelody(widget.melody);
    } finally {
      if (mounted) setState(() => _playingInstrumental = false);
    }
  }

  @override
  void dispose() {
    _midiPlayer.dispose();
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Playback'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Info row ───────────────────────────────────────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _InfoChip(
                      label: widget.instrument.label,
                      icon: Icons.music_note),
                  const SizedBox(width: 8),
                  _InfoChip(
                      label: widget.correctionMode.label,
                      icon: Icons.tune),
                  const SizedBox(width: 8),
                  _InfoChip(
                      label: '${widget.melody.notes.length} notes',
                      icon: Icons.queue_music),
                ],
              ),

              const SizedBox(height: 32),

              // ── Note timeline ──────────────────────────────────────────────
              Expanded(
                child: widget.melody.isEmpty
                    ? Center(
                        child: Text(
                          'No melody detected.',
                          style: theme.textTheme.bodyLarge,
                        ),
                      )
                    : _NoteTimeline(melody: widget.melody),
              ),

              const SizedBox(height: 24),

              // ── Play buttons ───────────────────────────────────────────────
              FilledButton.icon(
                onPressed: _playOriginal,
                icon: Icon(
                    _playingOriginal ? Icons.stop : Icons.record_voice_over),
                label: Text(_playingOriginal ? 'Stop' : '▶ Original'),
                style: FilledButton.styleFrom(
                  backgroundColor: theme.colorScheme.secondary,
                  minimumSize: const Size.fromHeight(52),
                ),
              ),

              const SizedBox(height: 12),

              FilledButton.icon(
                onPressed: _loadingSoundfont ? null : _playInstrumental,
                icon: Icon(
                    _playingInstrumental ? Icons.stop : Icons.piano),
                label: _loadingSoundfont
                    ? const Text('Loading…')
                    : Text(_playingInstrumental
                        ? 'Stop'
                        : '▶ Instrumental'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
              ),

              const SizedBox(height: 12),

              OutlinedButton.icon(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back),
                label: const Text('Re-record'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Sub-widgets
// ─────────────────────────────────────────────────────────────────────────────

class _InfoChip extends StatelessWidget {
  final String label;
  final IconData icon;

  const _InfoChip({required this.label, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Chip(
      avatar: Icon(icon, size: 16),
      label: Text(label, style: const TextStyle(fontSize: 12)),
      visualDensity: VisualDensity.compact,
    );
  }
}

class _NoteTimeline extends StatelessWidget {
  final Melody melody;

  const _NoteTimeline({required this.melody});

  static const _noteNames = [
    'C', 'C#', 'D', 'D#', 'E', 'F',
    'F#', 'G', 'G#', 'A', 'A#', 'B'
  ];

  String _midiToName(int midi) {
    final name = _noteNames[midi % 12];
    final octave = midi ~/ 12 - 1;
    return '$name$octave';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final totalMs = melody.totalDurationMs.toDouble();

    return LayoutBuilder(builder: (context, constraints) {
      final width = constraints.maxWidth;

      return SingleChildScrollView(
        child: SizedBox(
          width: width,
          height: 120,
          child: CustomPaint(
            painter: _TimelinePainter(
              notes: melody.notes,
              totalMs: totalMs,
              color: theme.colorScheme.primary,
              textColor: theme.colorScheme.onPrimary,
            ),
          ),
        ),
      );
    });
  }
}

class _TimelinePainter extends CustomPainter {
  final List<DetectedNote> notes;
  final double totalMs;
  final Color color;
  final Color textColor;

  _TimelinePainter({
    required this.notes,
    required this.totalMs,
    required this.color,
    required this.textColor,
  });

  static const _noteNames = [
    'C', 'C#', 'D', 'D#', 'E', 'F',
    'F#', 'G', 'G#', 'A', 'A#', 'B'
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (totalMs <= 0 || notes.isEmpty) return;

    final paint = Paint()..color = color;
    final textStyle = TextStyle(color: textColor, fontSize: 10);

    const double barHeight = 28;
    const double barY = (120 - barHeight) / 2;

    for (final note in notes) {
      final x = note.startMs / totalMs * size.width;
      final w = (note.durationMs / totalMs * size.width).clamp(4.0, size.width);
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, barY, w, barHeight),
        const Radius.circular(4),
      );
      canvas.drawRRect(rect, paint);

      final name = _noteNames[note.midiNote % 12] +
          (note.midiNote ~/ 12 - 1).toString();
      final tp = TextPainter(
        text: TextSpan(text: name, style: textStyle),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: w);

      if (tp.width + 4 <= w) {
        tp.paint(canvas, Offset(x + 4, barY + (barHeight - tp.height) / 2));
      }
    }
  }

  @override
  bool shouldRepaint(_TimelinePainter old) => notes != old.notes;
}
