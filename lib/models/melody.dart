import 'detected_note.dart';

class Melody {
  final List<DetectedNote> notes;
  final int totalDurationMs;

  const Melody({required this.notes, required this.totalDurationMs});

  bool get isEmpty => notes.isEmpty;

  factory Melody.empty() => const Melody(notes: [], totalDurationMs: 0);
}
