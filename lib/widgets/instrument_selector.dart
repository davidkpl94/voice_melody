import 'package:flutter/material.dart';

import '../models/instrument.dart';

class InstrumentSelector extends StatelessWidget {
  final Instrument selected;
  final ValueChanged<Instrument> onChanged;

  const InstrumentSelector({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: Instrument.values.map((instrument) {
          final isSelected = instrument == selected;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(instrument.label),
              selected: isSelected,
              onSelected: (_) => onChanged(instrument),
              selectedColor: Theme.of(context).colorScheme.primary,
              labelStyle: TextStyle(
                color: isSelected ? Colors.white : null,
                fontWeight:
                    isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
