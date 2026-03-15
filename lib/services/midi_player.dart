import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_midi_pro/flutter_midi_pro.dart';

import '../models/instrument.dart';
import '../models/melody.dart';

class MidiPlayerService {
  final MidiPro _midi = MidiPro();
  bool _isLoaded = false;
  bool _isPlaying = false;
  int _currentBank = 0;
  int _currentProgram = 0;

  bool get isPlaying => _isPlaying;

  static const String _soundfontAsset =
      'assets/soundfonts/GeneralUser_GS.sf2';

  /// Load the soundfont. Call once at app start.
  /// Throws a human-readable [Exception] if the SF2 asset is missing.
  Future<void> loadSoundfont({required Instrument instrument}) async {
    late final ByteData data;
    try {
      data = await rootBundle.load(_soundfontAsset);
    } catch (_) {
      throw Exception(
        'Soundfont not found.\n'
        'Download GeneralUser_GS.sf2 and place it at\n'
        'assets/soundfonts/GeneralUser_GS.sf2, then rebuild.',
      );
    }

    final bytes = data.buffer.asUint8List();
    _currentProgram = instrument.gmProgram;
    _currentBank = 0;

    await _midi.loadSoundfont(
      sf2Data: bytes,
      bank: _currentBank,
      program: _currentProgram,
    );
    _isLoaded = true;
  }

  /// Change the active instrument without reloading the soundfont.
  Future<void> changeInstrument(Instrument instrument) async {
    _currentProgram = instrument.gmProgram;
    if (_isLoaded) {
      await _midi.changePatch(
        bank: _currentBank,
        program: _currentProgram,
        channel: 0,
      );
    }
  }

  /// Play all notes in [melody] sequentially.
  Future<void> playMelody(Melody melody) async {
    if (!_isLoaded) return;
    _isPlaying = true;

    int previousEndMs = 0;
    for (final note in melody.notes) {
      if (!_isPlaying) break;

      final gapMs = (note.startMs - previousEndMs).clamp(0, 60000);
      if (gapMs > 0) {
        await Future.delayed(Duration(milliseconds: gapMs));
      }

      if (!_isPlaying) break;

      await _midi.playMidiNote(
        midi: note.midiNote,
        velocity: 90,
        channel: 0,
      );
      await Future.delayed(Duration(milliseconds: note.durationMs));
      await _midi.stopMidiNote(midi: note.midiNote, channel: 0);

      previousEndMs = note.endMs;
    }

    _isPlaying = false;
  }

  Future<void> stop() async {
    _isPlaying = false;
    // Stop all notes on channel 0.
    for (int midi = 0; midi < 128; midi++) {
      await _midi.stopMidiNote(midi: midi, channel: 0);
    }
  }

  void dispose() {
    _midi.dispose();
  }
}
