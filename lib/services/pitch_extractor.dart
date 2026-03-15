import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:pitch_detector_dart/pitch_detector.dart';

class PitchFrame {
  final int timeMs;
  final double hz;
  final double confidence;

  const PitchFrame({
    required this.timeMs,
    required this.hz,
    required this.confidence,
  });
}

/// Extracts a pitch curve from a 44100 Hz mono 16-bit PCM WAV file.
/// Runs in a background isolate via [compute]-style message passing.
Future<List<PitchFrame>> extractPitches(String wavPath) async {
  return Isolate.run(() => _extractPitchesSync(wavPath));
}

List<PitchFrame> _extractPitchesSync(String wavPath) {
  final bytes = File(wavPath).readAsBytesSync();
  final pcm = _decodePcmFromWav(bytes);

  const int sampleRate = 44100;
  const int windowSize = 2000; // ≈45ms
  const int hopSize = windowSize ~/ 2; // 50% overlap

  final detector = PitchDetector(sampleRate.toDouble(), windowSize);
  final frames = <PitchFrame>[];

  for (int offset = 0; offset + windowSize <= pcm.length; offset += hopSize) {
    final window = pcm.sublist(offset, offset + windowSize);
    final result = detector.getPitch(window);

    final timeMs = (offset / sampleRate * 1000).round();
    frames.add(PitchFrame(
      timeMs: timeMs,
      hz: result.pitch,
      confidence: result.probability,
    ));
  }

  return frames;
}

/// Decodes raw 16-bit signed little-endian PCM samples from a WAV file
/// and normalises them to the range [-1.0, 1.0].
List<double> _decodePcmFromWav(Uint8List bytes) {
  // WAV header is always 44 bytes for standard PCM.
  const int headerSize = 44;
  if (bytes.length <= headerSize) return [];

  final byteData = ByteData.sublistView(bytes, headerSize);
  final sampleCount = byteData.lengthInBytes ~/ 2;
  final samples = List<double>.filled(sampleCount, 0.0);

  for (int i = 0; i < sampleCount; i++) {
    final raw = byteData.getInt16(i * 2, Endian.little);
    samples[i] = raw / 32768.0;
  }

  return samples;
}
