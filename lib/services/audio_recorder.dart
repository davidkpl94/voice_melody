import 'dart:async';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';

class AudioRecorderService {
  static const int _maxDurationSec = 10;
  static const int _sampleRate = 44100;

  final AudioRecorder _recorder = AudioRecorder();
  Timer? _maxDurationTimer;
  bool _isRecording = false;

  bool get isRecording => _isRecording;

  /// Request microphone permission. Returns true if granted.
  Future<bool> requestPermission() async {
    final status = await Permission.microphone.request();
    return status.isGranted;
  }

  /// Start recording. Returns the file path where audio will be saved.
  /// [onMaxDuration] is called when the 10-second limit is reached.
  Future<String> startRecording({required VoidCallback onMaxDuration}) async {
    final granted = await requestPermission();
    if (!granted) {
      throw Exception('Microphone permission denied');
    }

    final dir = await getTemporaryDirectory();
    final path = '${dir.path}/voice_melody_recording.wav';

    // Delete previous recording if it exists.
    final file = File(path);
    if (await file.exists()) {
      await file.delete();
    }

    await _recorder.start(
      const RecordConfig(
        encoder: AudioEncoder.wav,
        sampleRate: _sampleRate,
        numChannels: 1,
      ),
      path: path,
    );
    _isRecording = true;

    _maxDurationTimer = Timer(
      const Duration(seconds: _maxDurationSec),
      () async {
        if (_isRecording) {
          await stopRecording();
          onMaxDuration();
        }
      },
    );

    return path;
  }

  /// Stop recording and return the path to the saved WAV file.
  Future<String?> stopRecording() async {
    _maxDurationTimer?.cancel();
    _maxDurationTimer = null;
    _isRecording = false;
    return _recorder.stop();
  }

  void dispose() {
    _maxDurationTimer?.cancel();
    _recorder.dispose();
  }
}

// Alias so services don't need to import flutter/foundation.dart.
typedef VoidCallback = void Function();
