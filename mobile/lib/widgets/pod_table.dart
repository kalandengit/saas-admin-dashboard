import 'package:flutter/material.dart';
import '../models/pod_info.dart';
import '../core/theme.dart';

/// Pod list table — shows name, status, ready, restarts, age.
class PodTable extends StatelessWidget {
  final List<PodInfo> pods;

  const PodTable({super.key, required this.pods});

  @override
  Widget build(BuildContext context) {
    if (pods.isEmpty) {
      return const Center(child: Text('No pods running'));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: pods.length,
      itemBuilder: (context, index) {
        final pod = pods[index];
        final statusColor = AppTheme.statusColor(pod.status.toLowerCase());

        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(pod.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.circle, size: 10, color: statusColor),
                    const SizedBox(width: 4),
                    Text(pod.status, style: TextStyle(fontSize: 12, color: statusColor)),
                    const Spacer(),
                    Text('Ready: ${pod.ready}', style: const TextStyle(fontSize: 12)),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text('Restarts: ${pod.restarts}',
                        style: TextStyle(
                          fontSize: 12,
                          color: pod.restarts > 5 ? Colors.red : Colors.grey[600],
                        )),
                    const Spacer(),
                    Text('Age: ${pod.age}', style: TextStyle(fontSize: 12, color: Colors.grey[600])),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
