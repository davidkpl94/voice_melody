enum Instrument {
  piano,
  flute,
  synthLead,
  violin,
  guitar,
  marimba;

  String get label {
    switch (this) {
      case Instrument.piano:
        return 'Piano';
      case Instrument.flute:
        return 'Flute';
      case Instrument.synthLead:
        return 'Synth';
      case Instrument.violin:
        return 'Violin';
      case Instrument.guitar:
        return 'Guitar';
      case Instrument.marimba:
        return 'Marimba';
    }
  }

  /// General MIDI program number (0-indexed).
  int get gmProgram {
    switch (this) {
      case Instrument.piano:
        return 0;
      case Instrument.flute:
        return 73;
      case Instrument.synthLead:
        return 80;
      case Instrument.violin:
        return 40;
      case Instrument.guitar:
        return 24;
      case Instrument.marimba:
        return 12;
    }
  }
}
