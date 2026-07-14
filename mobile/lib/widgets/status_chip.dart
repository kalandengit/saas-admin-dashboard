import 'package:flutter/material.dart';
import '../core/theme.dart';

/// Colored status chip — running=green, stopped=amber, error=red.
/// Status is never conveyed by color alone (WCAG 1.4.1) — always has text + icon.
class StatusChip extends StatelessWidget {
  final String status;

  const StatusChip({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final color = AppTheme.statusColor(status);
    final icon = AppTheme.statusIcon(status);

    return Chip(
      avatar: Icon(icon, size: 16, color: color),
      label: Text(status, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600)),
      backgroundColor: color.withOpacity(0.1),
      side: BorderSide(color: color.withOpacity(0.3)),
      visualDensity: VisualDensity.compact,
    );
  }
}
