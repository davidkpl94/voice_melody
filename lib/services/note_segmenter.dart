import 'dart:math' as math;

import '../models/detected_note.dart';
import 'pitch_extractor.dart';

/// Converts a raw pitch curve into a list of discrete [DetectedNote]s.
class NoteSegmenter {
  static const double _confidenceThreshold = 0.85;
  static const double _maxSemitoneJump = 2.0;

  /// [minDurationMs] controls the shortest note kept (mode-dependent).
  List<DetectedNote> segment(
    List<PitchFrame> frames, {
    required int minDurationMs,
  }) {
    // 1. Filter low-confidence frames (mark as silence).
    final voiced = frames
        .map((f) => f.confidence >= _confidenceThreshold ? f : null)
        .toList();

    // 2. Group consecutive voiced frames; split on large pitch jumps.
    final groups = <List<PitchFrame>>[];
    List<PitchFrame> current = [];

    for (int i = 0; i < voiced.length; i++) {
      final frame = voiced[i];
      if (frame == null) {
        if (current.isNotEmpty) {
          groups.add(List.of(current));
          current = [];
        }
        continue;
      }
      if (current.isNotEmpty) {
        final semitones =
            (_hzToMidi(frame.hz) - _hzToMidi(current.last.hz)).abs();
        if (semitones > _maxSemitoneJump) {
          groups.add(List.of(current));
          current = [];
        }
      }
      current.add(frame);
    }
    if (current.isNotEmpty) groups.add(current);

    // 3. Convert each group to a DetectedNote.
    final notes = <DetectedNote>[];
    for (final group in groups) {
      final medianHz = _median(group.map((f) => f.hz).toList());
      final midiNote = _hzToMidi(medianHz).round().clamp(0, 127);
      final startMs = group.first.timeMs;

      // End time = last frame's time + approximate window duration (~45ms).
      const int windowDurationMs = 45;
      final endMs = group.last.timeMs + windowDurationMs;
      final durationMs = endMs - startMs;

      if (durationMs >= minDurationMs) {
        notes.add(DetectedNote(
          pitchHz: medianHz,
          midiNote: midiNote,
          startMs: startMs,
          durationMs: durationMs,
        ));
      }
    }

    return notes;
  }

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  /// Converts frequency in Hz to a (possibly fractional) MIDI note number.
  /// MIDI 69 = A4 = 440 Hz.
  static double _hzToMidi(double hz) {
    if (hz <= 0) return 0;
    return 69 + 12 * math.log(hz / 440) / math.log(2);
  }

  static double _median(List<double> values) {
    if (values.isEmpty) return 0;
    final sorted = List.of(values)..sort();
    final mid = sorted.length ~/ 2;
    return sorted.length.isOdd
        ? sorted[mid]
        : (sorted[mid - 1] + sorted[mid]) / 2;
  }
}
