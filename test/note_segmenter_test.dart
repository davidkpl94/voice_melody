import 'package:flutter_test/flutter_test.dart';
import 'package:voice_melody/services/note_segmenter.dart';
import 'package:voice_melody/services/pitch_extractor.dart';

void main() {
  final segmenter = NoteSegmenter();

  // Helper: build a list of high-confidence frames for a given frequency,
  // spanning [startMs, endMs) in 22ms steps (≈ 50% hop of a 45ms window).
  List<PitchFrame> _frames(double hz, int startMs, int endMs) {
    final frames = <PitchFrame>[];
    for (int t = startMs; t < endMs; t += 22) {
      frames.add(PitchFrame(timeMs: t, hz: hz, confidence: 0.95));
    }
    return frames;
  }

  test('detects C4 and A4 from synthetic F0 curve', () {
    const double c4Hz = 261.63;
    const double a4Hz = 440.00;

    // C4 for 500ms, silence for 50ms, A4 for 300ms.
    final frames = [
      ..._frames(c4Hz, 0, 500),
      PitchFrame(timeMs: 500, hz: 0, confidence: 0.0), // silence gap
      PitchFrame(timeMs: 522, hz: 0, confidence: 0.0),
      ..._frames(a4Hz, 550, 850),
    ];

    final notes = segmenter.segment(frames, minDurationMs: 100);

    expect(notes.length, 2);
    expect(notes[0].midiNote, 60); // C4
    expect(notes[1].midiNote, 69); // A4
  });

  test('discards notes shorter than minDurationMs', () {
    const double c4Hz = 261.63;

    // Very short note: 40ms.
    final frames = _frames(c4Hz, 0, 40);
    final notes = segmenter.segment(frames, minDurationMs: 100);
    expect(notes, isEmpty);
  });

  test('splits on large pitch jump (> 2 semitones)', () {
    // C4 (261Hz) immediately followed by E4 (330Hz) — interval of 4 semitones.
    final frames = [
      ...[
        PitchFrame(timeMs: 0, hz: 261.63, confidence: 0.95),
        PitchFrame(timeMs: 22, hz: 261.63, confidence: 0.95),
        PitchFrame(timeMs: 44, hz: 261.63, confidence: 0.95),
        PitchFrame(timeMs: 66, hz: 261.63, confidence: 0.95),
        PitchFrame(timeMs: 88, hz: 261.63, confidence: 0.95),
        PitchFrame(timeMs: 110, hz: 261.63, confidence: 0.95),
      ],
      ...[
        PitchFrame(timeMs: 132, hz: 329.63, confidence: 0.95),
        PitchFrame(timeMs: 154, hz: 329.63, confidence: 0.95),
        PitchFrame(timeMs: 176, hz: 329.63, confidence: 0.95),
        PitchFrame(timeMs: 198, hz: 329.63, confidence: 0.95),
        PitchFrame(timeMs: 220, hz: 329.63, confidence: 0.95),
        PitchFrame(timeMs: 242, hz: 329.63, confidence: 0.95),
      ],
    ];

    final notes = segmenter.segment(frames, minDurationMs: 50);
    expect(notes.length, 2);
    expect(notes[0].midiNote, 60); // C4
    expect(notes[1].midiNote, 64); // E4
  });

  test('returns empty list for all-silence input', () {
    final frames = List.generate(
      20,
      (i) => PitchFrame(timeMs: i * 22, hz: 0, confidence: 0.0),
    );
    final notes = segmenter.segment(frames, minDurationMs: 50);
    expect(notes, isEmpty);
  });
}
