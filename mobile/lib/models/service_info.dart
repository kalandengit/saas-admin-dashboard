class ServiceInfo {
  final String name;
  final String type;
  final List<String> ports;
  final String clusterIp;

  ServiceInfo({
    required this.name,
    required this.type,
    required this.ports,
    required this.clusterIp,
  });

  factory ServiceInfo.fromJson(Map<String, dynamic> json) {
    return ServiceInfo(
      name: json['name'] ?? '',
      type: json['type'] ?? 'ClusterIP',
      ports: (json['ports'] as List?)?.map((e) => e.toString()).toList() ?? [],
      clusterIp: json['cluster_ip'] ?? '',
    );
  }
}
