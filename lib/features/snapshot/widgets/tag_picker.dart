import 'package:flutter/material.dart';

class TagPicker extends StatelessWidget {
  const TagPicker({
    super.key,
    required this.options,
    required this.selected,
    required this.onToggle,
  });
  final List<String> options;
  final Set<String> selected;
  final void Function(String) onToggle;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final tag in options)
          FilterChip(
            label: Text(tag),
            selected: selected.contains(tag),
            onSelected: (_) => onToggle(tag),
          ),
      ],
    );
  }
}
