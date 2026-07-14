class CreateProjectRequest {
  final String name;
  final String image;
  final int port;
  final int nodePort;
  final int replicas;
  final Map<String, String> envVars;
  final Map<String, String> secretVars;

  CreateProjectRequest({
    required this.name,
    required this.image,
    required this.port,
    required this.nodePort,
    required this.replicas,
    required this.envVars,
    required this.secretVars,
  });

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'image': image,
      'port': port,
      'node_port': nodePort,
      'replicas': replicas,
      'env_vars': envVars,
      'secret_vars': secretVars,
    };
  }
}
