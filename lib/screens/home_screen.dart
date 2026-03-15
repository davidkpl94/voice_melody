import 'package:flutter/material.dart';

import '../models/correction_mode.dart';
import '../models/instrument.dart';
import '../models/melody.dart';
import '../services/audio_recorder.dart';
import '../services/midi_player.dart';
import '../services/note_segmenter.dart';
import '../services/pitch_extractor.dart';
import '../services/quantizer.dart';
import '../widgets/correction_slider.dart';
import '../widgets/instrument_selector.dart';
import '../widgets/record_button.dart';
import 'playback_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _recorder = AudioRecorderService();
  final _segmenter = NoteSegmenter();
  final _quantizer = Quantizer();

  Instrument _instrument = Instrument.piano;
  CorrectionMode _mode = CorrectionMode.balanced;

  bool _isRecording = false;
  bool _isProcessing = false;
  String? _recordingPath;
  String? _statusMessage;

  @override
  void dispose() {
    _recorder.dispose();
    super.dispose();
  }

  Future<void> _toggleRecording() async {
    if (_isRecording) {
      final path = await _recorder.stopRecording();
      setState(() {
        _isRecording = false;
        _recordingPath = path;
        _statusMessage = 'Recording saved. Tap Process to continue.';
      });
    } else {
      try {
        await _recorder.startRecording(
          onMaxDuration: () {
            setState(() {
              _isRecording = false;
              _statusMessage =
                  'Max 10 seconds reached. Tap Process to continue.';
            });
          },
        );
        setState(() {
          _isRecording = true;
          _recordingPath = null;
          _statusMessage = 'Recording… tap again to stop.';
        });
      } catch (e) {
        setState(() => _statusMessage = e.toString());
      }
    }
  }

  Future<void> _processRecording() async {
    if (_recordingPath == null) return;
    setState(() {
      _isProcessing = true;
      _statusMessage = 'Extracting pitch…';
    });

    try {
      final frames = await extractPitches(_recordingPath!);

      setState(() => _statusMessage = 'Detecting notes…');
      final rawNotes = _segmenter.segment(
        frames,
        minDurationMs: _mode.minDurationMs,
      );

      if (rawNotes.isEmpty) {
        setState(() {
          _isProcessing = false;
          _statusMessage = 'No melody detected. Try humming louder or longer.';
        });
        return;
      }

      final melody = _quantizer.quantize(rawNotes, _mode);

      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PlaybackScreen(
            melody: melody,
            instrument: _instrument,
            correctionMode: _mode,
            recordingPath: _recordingPath!,
          ),
        ),
      );
    } catch (e) {
      setState(() => _statusMessage = 'Error: $e');
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Voice Melody'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: Column(
            children: [
              // ── Instrument selector ────────────────────────────────────────
              Text(
                'Instrument',
                style: theme.textTheme.labelLarge
                    ?.copyWith(color: theme.colorScheme.secondary),
              ),
              const SizedBox(height: 8),
              InstrumentSelector(
                selected: _instrument,
                onChanged: (i) => setState(() => _instrument = i),
              ),

              const SizedBox(height: 24),

              // ── Correction mode ────────────────────────────────────────────
              Text(
                'Correction Mode',
                style: theme.textTheme.labelLarge
                    ?.copyWith(color: theme.colorScheme.secondary),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: CorrectionSlider(
                  selected: _mode,
                  onChanged: (m) => setState(() => _mode = m),
                ),
              ),

              const Spacer(),

              // ── Status message ─────────────────────────────────────────────
              if (_statusMessage != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Text(
                    _statusMessage!,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: theme.colorScheme.secondary),
                  ),
                ),

              const SizedBox(height: 24),

              // ── Record button ──────────────────────────────────────────────
              RecordButton(
                isRecording: _isRecording,
                onTap: _isProcessing ? () {} : _toggleRecording,
              ),

              const SizedBox(height: 8),
              Text(
                _isRecording ? 'Tap to stop' : 'Tap to record',
                style: theme.textTheme.bodySmall,
              ),

              const SizedBox(height: 32),

              // ── Process button ─────────────────────────────────────────────
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: (_recordingPath != null && !_isProcessing)
                    ? FilledButton.icon(
                        key: const ValueKey('process'),
                        onPressed: _processRecording,
                        icon: const Icon(Icons.auto_fix_high),
                        label: const Text('Process'),
                      )
                    : _isProcessing
                        ? const SizedBox(
                            key: ValueKey('spinner'),
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const SizedBox.shrink(key: ValueKey('empty')),
              ),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
