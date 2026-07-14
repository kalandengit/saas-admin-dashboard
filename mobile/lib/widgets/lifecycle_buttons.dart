import 'package:flutter/material.dart';

/// Lifecycle action buttons — Start, Stop, Restart, Delete.
/// Matches the web dashboard's button row pattern.
class LifecycleButtons extends StatelessWidget {
  final bool isRunning;
  final bool isActionInProgress;
  final VoidCallback onStart;
  final VoidCallback onStop;
  final VoidCallback onRestart;
  final VoidCallback onDelete;

  const LifecycleButtons({
    super.key,
    required this.isRunning,
    required this.isActionInProgress,
    required this.onStart,
    required this.onStop,
    required this.onRestart,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        FilledButton.icon(
          onPressed: isActionInProgress ? null : onStart,
          icon: const Icon(Icons.play_arrow),
          label: const Text('Start'),
          style: FilledButton.styleFrom(backgroundColor: Colors.green),
        ),
        FilledButton.icon(
          onPressed: isActionInProgress ? null : onStop,
          icon: const Icon(Icons.stop),
          label: const Text('Stop'),
          style: FilledButton.styleFrom(backgroundColor: Colors.orange),
        ),
        OutlinedButton.icon(
          onPressed: isActionInProgress ? null : onRestart,
          icon: const Icon(Icons.restart_alt),
          label: const Text('Restart'),
        ),
        OutlinedButton.icon(
          onPressed: isActionInProgress ? null : onDelete,
          icon: const Icon(Icons.delete, color: Colors.red),
          label: const Text('Delete', style: TextStyle(color: Colors.red)),
          style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.red)),
        ),
      ],
    );
  }
}
