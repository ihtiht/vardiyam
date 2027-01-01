import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../models/shift_models.dart';

class ShiftPhasePill extends StatelessWidget {
  final ShiftPhase phase;
  final bool compact;

  const ShiftPhasePill({
    super.key,
    required this.phase,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 12,
        vertical: compact ? 4 : 6,
      ),
      decoration: BoxDecoration(
        color: phase.color.withOpacity(0.16),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: phase.color.withOpacity(0.45), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(phase.icon, size: compact ? 13 : 16, color: phase.color),
          const SizedBox(width: 5),
          Text(
            compact ? phase.shortTitle : phase.title,
            style: TextStyle(
              color: phase.color,
              fontWeight: FontWeight.w700,
              fontSize: compact ? 11.5 : 13,
            ),
          ),
        ],
      ),
    );
  }
}

class LeavePill extends StatelessWidget {
  final bool compact;

  const LeavePill({super.key, this.compact = false});

  @override
  Widget build(BuildContext context) {
    const color = ShiftPalette.leave;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 12,
        vertical: compact ? 4 : 6,
      ),
      decoration: BoxDecoration(
        color: color.withOpacity(0.18),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withOpacity(0.55), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.beach_access_rounded,
              size: compact ? 13 : 16, color: color),
          const SizedBox(width: 5),
          Text(
            'İzin',
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w700,
              fontSize: compact ? 11.5 : 13,
            ),
          ),
        ],
      ),
    );
  }
}

class ShiftGroupSelector extends StatelessWidget {
  final ShiftGroup selected;
  final ValueChanged<ShiftGroup> onChanged;

  const ShiftGroupSelector({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: ShiftGroup.values.map((group) {
        final isSelected = group == selected;
        final scheme = Theme.of(context).colorScheme;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: group == ShiftGroup.D ? 0 : 8),
            child: InkWell(
              onTap: () => onChanged(group),
              borderRadius: BorderRadius.circular(14),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(vertical: 11),
                decoration: BoxDecoration(
                  color: isSelected ? scheme.primary : scheme.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isSelected
                        ? scheme.primary
                        : Theme.of(context).dividerColor,
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  group.label,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: isSelected
                        ? scheme.onPrimary
                        : scheme.onSurface.withOpacity(0.85),
                  ),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
