import 'dart:math' as math;

import '../models/correction_mode.dart';
import '../models/detected_note.dart';
import '../models/melody.dart';

/// Applies pitch/timing correction to a raw list of notes.
class Quantizer {
  Melody quantize(List<DetectedNote> rawNotes, CorrectionMode mode) {
    if (rawNotes.isEmpty) {
      return Melody.empty();
    }

    final totalDuration =
        rawNotes.map((n) => n.endMs).reduce(math.max);

    switch (mode) {
      case CorrectionMode.raw:
        return Melody(notes: rawNotes, totalDurationMs: totalDuration);

      case CorrectionMode.balanced:
        return Melody(
          notes: _applyBalanced(rawNotes),
          totalDurationMs: totalDuration,
        );

      case CorrectionMode.clean:
        final cleaned = _applyClean(rawNotes);
        return Melody(
          notes: cleaned,
          totalDurationMs: cleaned.isEmpty
              ? totalDuration
              : cleaned.map((n) => n.endMs).reduce(math.max),
        );
    }
  }

  // ---------------------------------------------------------------------------
  // BALANCED: snap pitch to nearest semitone + merge consecutive same-notes
  // ---------------------------------------------------------------------------

  List<DetectedNote> _applyBalanced(List<DetectedNote> notes) {
    // 1. Snap pitch.
    final snapped = notes
        .map((n) => DetectedNote(
              pitchHz: n.pitchHz,
              midiNote: n.midiNote, // already integer from segmenter
              startMs: n.startMs,
              durationMs: n.durationMs,
            ))
        .toList();

    // 2. Merge adjacent notes with the same MIDI value.
    final merged = <DetectedNote>[];
    for (final note in snapped) {
      if (merged.isNotEmpty && merged.last.midiNote == note.midiNote) {
        final prev = merged.removeLast();
        merged.add(DetectedNote(
          pitchHz: prev.pitchHz,
          midiNote: prev.midiNote,
          startMs: prev.startMs,
          durationMs: note.endMs - prev.startMs,
        ));
      } else {
        merged.add(note);
      }
    }
    return merged;
  }

  // ---------------------------------------------------------------------------
  // CLEAN: strict semitone snap + BPM estimation + 16th-note grid quantization
  // ---------------------------------------------------------------------------

  List<DetectedNote> _applyClean(List<DetectedNote> notes) {
    if (notes.isEmpty) return [];

    final bpm = _estimateBpm(notes);
    // Duration of one 16th-note in ms.
    final sixteenthMs = (60000 / bpm / 4).round();

    final quantized = <DetectedNote>[];
    for (final note in notes) {
      final qStart = _roundToGrid(note.startMs, sixteenthMs);
      final qDuration =
          math.max(sixteenthMs, _roundToGrid(note.durationMs, sixteenthMs));
      quantized.add(DetectedNote(
        pitchHz: note.pitchHz,
        midiNote: note.midiNote,
        startMs: qStart,
        durationMs: qDuration,
      ));
    }
    return quantized;
  }

  /// Estimates BPM from the median inter-note gap.
  double _estimateBpm(List<DetectedNote> notes) {
    if (notes.length < 2) return 120;

    final gaps = <int>[];
    for (int i = 1; i < notes.length; i++) {
      gaps.add(notes[i].startMs - notes[i - 1].startMs);
    }
    gaps.sort();
    final medianGap = gaps[gaps.length ~/ 2];

    // Interpret median gap as one beat and convert to BPM.
    // Clamp to a sensible range [40, 240].
    final bpm = (60000 / medianGap).clamp(40.0, 240.0);
    return bpm;
  }

  int _roundToGrid(int value, int gridSize) {
    if (gridSize == 0) return value;
    return ((value / gridSize).round() * gridSize);
  }
}
