enum CorrectionMode {
  raw,
  balanced,
  clean;

  String get label {
    switch (this) {
      case CorrectionMode.raw:
        return 'RAW';
      case CorrectionMode.balanced:
        return 'BALANCED';
      case CorrectionMode.clean:
        return 'CLEAN';
    }
  }

  /// Minimum note duration in milliseconds for this mode.
  int get minDurationMs {
    switch (this) {
      case CorrectionMode.raw:
        return 50;
      case CorrectionMode.balanced:
        return 100;
      case CorrectionMode.clean:
        return 150;
    }
  }
}
