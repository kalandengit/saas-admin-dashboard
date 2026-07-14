import 'api_client.dart';
import '../models/health_status.dart';
import '../models/project_summary.dart';
import '../models/project_detail.dart';
import '../models/create_project_request.dart';

/// Typed endpoint wrappers — one method per API endpoint.
/// Mirrors the ai-quran-teacher APIService pattern: thin typed wrappers
/// over a generic HTTP client.
class ApiEndpoints {
  final ApiClient _client;
  ApiEndpoints(this._client);

  // --- Health ---

  Future<HealthStatus> health() async {
    return _client.get('/health', parser: (d) => HealthStatus.fromJson(d));
  }

  // --- Projects ---

  Future<List<ProjectSummary>> listProjects() async {
    return _client.get('/api/v1/projects', parser: (d) {
      final list = d as List;
      return list.map((e) => ProjectSummary.fromJson(e)).toList();
    });
  }

  Future<ProjectDetail> getProject(String name) async {
    return _client.get('/api/v1/projects/$name', parser: (d) => ProjectDetail.fromJson(d));
  }

  // --- Lifecycle ---

  Future<Map<String, dynamic>> startProject(String name) async {
    return _client.post('/api/v1/projects/$name/start', parser: (d) => d as Map<String, dynamic>);
  }

  Future<Map<String, dynamic>> stopProject(String name) async {
    return _client.post('/api/v1/projects/$name/stop', parser: (d) => d as Map<String, dynamic>);
  }

  Future<Map<String, dynamic>> restartProject(String name) async {
    return _client.post('/api/v1/projects/$name/restart', parser: (d) => d as Map<String, dynamic>);
  }

  Future<Map<String, dynamic>> deleteProject(String name) async {
    // DELETE returns a JSON body
    return _client.delete('/api/v1/projects/$name').then((_) => {});
  }

  // --- Config ---

  Future<Map<String, dynamic>> getConfig(String project, String configmap) async {
    return _client.get('/api/v1/projects/$project/config/$configmap', parser: (d) => d as Map<String, dynamic>);
  }

  Future<Map<String, dynamic>> updateConfig(String project, String configmap, Map<String, String> data) async {
    return _client.put(
      '/api/v1/projects/$project/config/$configmap',
      body: {'configmap_name': configmap, 'data': data},
      parser: (d) => d as Map<String, dynamic>,
    );
  }

  // --- Create ---

  Future<Map<String, dynamic>> createProject(CreateProjectRequest req) async {
    return _client.post('/api/v1/projects', body: req.toJson(), parser: (d) => d as Map<String, dynamic>);
  }

  // --- Logs ---

  Future<String> getLogs(String project, String pod, {int tailLines = 200}) async {
    return _client.getText('/api/v1/projects/$project/logs/$pod?tail_lines=$tailLines');
  }

  // --- Billing ---

  Future<Map<String, dynamic>> getBillingStatus() async {
    return _client.get('/api/v1/billing/status', parser: (d) => d as Map<String, dynamic>);
  }

  Future<List<dynamic>> getPlans() async {
    return _client.get('/api/v1/billing/plans', parser: (d) => d as List);
  }

  Future<Map<String, dynamic>> createCheckout(String plan) async {
    return _client.post('/api/v1/billing/checkout', body: {'plan': plan}, parser: (d) => d as Map<String, dynamic>);
  }

  Future<Map<String, dynamic>> createPortal() async {
    return _client.post('/api/v1/billing/portal', parser: (d) => d as Map<String, dynamic>);
  }
}
