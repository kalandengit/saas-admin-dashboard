class HealthStatus {
  final String status;
  final bool clusterConnected;
  final int nodeCount;

  HealthStatus({
    required this.status,
    required this.clusterConnected,
    required this.nodeCount,
  });

  factory HealthStatus.fromJson(Map<String, dynamic> json) {
    return HealthStatus(
      status: json['status'] ?? 'unknown',
      clusterConnected: json['cluster_connected'] ?? false,
      nodeCount: json['node_count'] ?? 0,
    );
  }
}
