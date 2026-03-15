class DetectedNote {
  final double pitchHz;
  final int midiNote;
  final int startMs;
  final int durationMs;

  const DetectedNote({
    required this.pitchHz,
    required this.midiNote,
    required this.startMs,
    required this.durationMs,
  });

  int get endMs => startMs + durationMs;

  @override
  String toString() =>
      'DetectedNote(midi: $midiNote, hz: ${pitchHz.toStringAsFixed(1)}, '
      'start: ${startMs}ms, dur: ${durationMs}ms)';
}
