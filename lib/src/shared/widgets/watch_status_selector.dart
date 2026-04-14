import 'package:flutter/material.dart';
import '../../models/media.dart';

class WatchStatusSelector extends StatelessWidget {
  const WatchStatusSelector({
    super.key,
    required this.selectedStatus,
    required this.onSelected,
  });

  final WatchStatus selectedStatus;
  final ValueChanged<WatchStatus> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: WatchStatus.values.map((status) {
        final bool isSelected = status == selectedStatus;
        return ChoiceChip(
          label: Text(status.label),
          selected: isSelected,
          onSelected: (_) => onSelected(status),
        );
      }).toList(),
    );
  }
}
