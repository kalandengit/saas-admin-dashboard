import 'pod_info.dart';
import 'service_info.dart';

class DeploymentInfo {
  final String name;
  final String replicas;
  final String image;

  DeploymentInfo({required this.name, required this.replicas, required this.image});

  factory DeploymentInfo.fromJson(Map<String, dynamic> json) {
    return DeploymentInfo(
      name: json['name'] ?? '',
      replicas: json['replicas'] ?? '',
      image: json['image'] ?? '',
    );
  }
}

class ProjectDetail {
  final String name;
  final String namespace;
  final String status;
  final List<DeploymentInfo> deployments;
  final List<PodInfo> pods;
  final List<ServiceInfo> services;
  final List<String> configmaps;
  final List<String> secrets;
  final int? nodePort;

  ProjectDetail({
    required this.name,
    required this.namespace,
    required this.status,
    required this.deployments,
    required this.pods,
    required this.services,
    required this.configmaps,
    required this.secrets,
    this.nodePort,
  });

  factory ProjectDetail.fromJson(Map<String, dynamic> json) {
    return ProjectDetail(
      name: json['name'] ?? '',
      namespace: json['namespace'] ?? '',
      status: json['status'] ?? 'unknown',
      deployments: ((json['deployments'] as List?) ?? [])
          .map((e) => DeploymentInfo.fromJson(e as Map<String, dynamic>))
          .toList(),
      pods: ((json['pods'] as List?) ?? [])
          .map((e) => PodInfo.fromJson(e as Map<String, dynamic>))
          .toList(),
      services: ((json['services'] as List?) ?? [])
          .map((e) => ServiceInfo.fromJson(e as Map<String, dynamic>))
          .toList(),
      configmaps: (json['configmaps'] as List?)?.map((e) => e.toString()).toList() ?? [],
      secrets: (json['secrets'] as List?)?.map((e) => e.toString()).toList() ?? [],
      nodePort: json['node_port'],
    );
  }
}
