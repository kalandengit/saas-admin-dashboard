import 'package:flutter/material.dart';
import '../models/project_summary.dart';
import 'status_chip.dart';

/// Project card for the dashboard list — shows name, status, replicas, NodePort.
class ProjectCard extends StatelessWidget {
  final ProjectSummary project;
  final VoidCallback onTap;

  const ProjectCard({super.key, required this.project, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      project.name,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  StatusChip(status: project.status),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.dns, size: 16, color: Colors.grey[600]),
                  const SizedBox(width: 4),
                  Text('${project.deployments} deploy · ${project.pods} pods',
                      style: TextStyle(fontSize: 13, color: Colors.grey[600])),
                  const Spacer(),
                  if (project.replicas.isNotEmpty) ...[
                    Icon(Icons.repeat, size: 16, color: Colors.grey[600]),
                    const SizedBox(width: 4),
                    Text(project.replicas, style: TextStyle(fontSize: 13, color: Colors.grey[600])),
                  ],
                ],
              ),
              if (project.nodePort != null) ...[
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(Icons.public, size: 16, color: Colors.grey[600]),
                    const SizedBox(width: 4),
                    Text(':${project.nodePort}',
                        style: TextStyle(fontSize: 13, color: Colors.blue[700])),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
