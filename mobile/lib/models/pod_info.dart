class PodInfo {
  final String name;
  final String status;
  final String ready;
  final int restarts;
  final String age;
  final String node;

  PodInfo({
    required this.name,
    required this.status,
    required this.ready,
    required this.restarts,
    required this.age,
    required this.node,
  });

  factory PodInfo.fromJson(Map<String, dynamic> json) {
    return PodInfo(
      name: json['name'] ?? '',
      status: json['status'] ?? '',
      ready: json['ready'] ?? '',
      restarts: json['restarts'] ?? 0,
      age: json['age'] ?? '',
      node: json['node'] ?? '',
    );
  }
}
