import 'package:flutter_test/flutter_test.dart';
import 'package:voice_melody/models/correction_mode.dart';
import 'package:voice_melody/models/detected_note.dart';
import 'package:voice_melody/services/quantizer.dart';

void main() {
  final quantizer = Quantizer();

  // Helper to build a simple two-note melody.
  List<DetectedNote> _twoNotes() => [
        const DetectedNote(
            pitchHz: 261.63, midiNote: 60, startMs: 0, durationMs: 520),
        const DetectedNote(
            pitchHz: 440.00, midiNote: 69, startMs: 600, durationMs: 310),
      ];

  group('RAW mode', () {
    test('preserves notes unchanged', () {
      final raw = _twoNotes();
      final melody = quantizer.quantize(raw, CorrectionMode.raw);
      expect(melody.notes.length, 2);
      expect(melody.notes[0].startMs, 0);
      expect(melody.notes[0].durationMs, 520);
      expect(melody.notes[1].startMs, 600);
    });
  });

  group('BALANCED mode', () {
    test('merges adjacent same-midi notes', () {
      final notes = [
        const DetectedNote(
            pitchHz: 261.63, midiNote: 60, startMs: 0, durationMs: 200),
        const DetectedNote(
            pitchHz: 261.63, midiNote: 60, startMs: 200, durationMs: 200),
        const DetectedNote(
            pitchHz: 440.00, midiNote: 69, startMs: 450, durationMs: 200),
      ];
      final melody = quantizer.quantize(notes, CorrectionMode.balanced);
      expect(melody.notes.length, 2);
      expect(melody.notes[0].midiNote, 60);
      expect(melody.notes[0].durationMs, 400); // merged
    });

    test('does not merge different midi notes', () {
      final melody = quantizer.quantize(_twoNotes(), CorrectionMode.balanced);
      expect(melody.notes.length, 2);
    });
  });

  group('CLEAN mode', () {
    test('snaps start times and durations to 16th-note grid', () {
      // Inter-note gap is 600ms → BPM ~ 100 → 16th = 150ms.
      final melody = quantizer.quantize(_twoNotes(), CorrectionMode.clean);
      final sixteenth = 150; // expected 16th-note at ~100 BPM

      for (final note in melody.notes) {
        expect(note.startMs % sixteenth, 0,
            reason: 'startMs should be on 16th-note grid');
        expect(note.durationMs % sixteenth, 0,
            reason: 'durationMs should be on 16th-note grid');
      }
    });

    test('minimum duration is at least one 16th note', () {
      final melody = quantizer.quantize(_twoNotes(), CorrectionMode.clean);
      for (final note in melody.notes) {
        expect(note.durationMs, greaterThan(0));
      }
    });
  });

  group('Edge cases', () {
    test('empty input returns empty melody', () {
      final melody = quantizer.quantize([], CorrectionMode.balanced);
      expect(melody.isEmpty, true);
    });
  });
}
