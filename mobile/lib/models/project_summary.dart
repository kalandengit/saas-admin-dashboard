class ProjectSummary {
  final String name;
  final String namespace;
  final String status; // running|stopped|error|not-deployed|no-runtime
  final String replicas;
  final int? nodePort;
  final int deployments;
  final int pods;

  ProjectSummary({
    required this.name,
    required this.namespace,
    required this.status,
    required this.replicas,
    this.nodePort,
    required this.deployments,
    required this.pods,
  });

  factory ProjectSummary.fromJson(Map<String, dynamic> json) {
    return ProjectSummary(
      name: json['name'] ?? '',
      namespace: json['namespace'] ?? '',
      status: json['status'] ?? 'unknown',
      replicas: json['replicas'] ?? '',
      nodePort: json['node_port'],
      deployments: json['deployments'] ?? 0,
      pods: json['pods'] ?? 0,
    );
  }
}
