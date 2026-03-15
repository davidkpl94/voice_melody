import 'package:flutter/material.dart';

import '../models/correction_mode.dart';

class CorrectionSlider extends StatelessWidget {
  final CorrectionMode selected;
  final ValueChanged<CorrectionMode> onChanged;

  const CorrectionSlider({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<CorrectionMode>(
      segments: CorrectionMode.values
          .map((mode) => ButtonSegment(
                value: mode,
                label: Text(mode.label),
              ))
          .toList(),
      selected: {selected},
      onSelectionChanged: (set) => onChanged(set.first),
      style: ButtonStyle(
        textStyle: WidgetStateProperty.all(
          const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
