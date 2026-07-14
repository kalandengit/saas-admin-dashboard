import 'dart:async';
import 'package:flutter/foundation.dart';
import '../core/api_endpoints.dart';
import '../models/project_summary.dart';

/// Manages the project list with auto-polling (every 15s, matching the web dashboard).
class ProjectListViewModel extends ChangeNotifier {
  final ApiEndpoints api;
  Timer? _pollTimer;

  List<ProjectSummary> _projects = [];
  bool _isLoading = false;
  String? _errorMessage;

  ProjectListViewModel({required this.api});

  List<ProjectSummary> get projects => _projects;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  int get runningCount => _projects.where((p) => p.status == 'running').length;
  int get stoppedCount => _projects.where((p) => p.status == 'stopped').length;

  /// Fetch the project list immediately.
  Future<void> refresh() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _projects = await api.listProjects();
    } catch (e) {
      _errorMessage = e.toString();
    }
    _isLoading = false;
    notifyListeners();
  }

  /// Start auto-polling every 15 seconds.
  void startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 15), (_) => refresh());
  }

  /// Stop auto-polling.
  void stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  @override
  void dispose() {
    stopPolling();
    super.dispose();
  }
}
