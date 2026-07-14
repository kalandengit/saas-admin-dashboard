import 'package:flutter/foundation.dart';
import '../core/api_endpoints.dart';
import '../models/project_detail.dart';

/// Manages a single project's detail + lifecycle actions (start/stop/restart/delete).
class ProjectDetailViewModel extends ChangeNotifier {
  final ApiEndpoints api;

  ProjectDetail? _project;
  bool _isLoading = false;
  bool _isActionInProgress = false;
  String? _errorMessage;
  String? _actionMessage;

  ProjectDetailViewModel({required this.api});

  ProjectDetail? get project => _project;
  bool get isLoading => _isLoading;
  bool get isActionInProgress => _isActionInProgress;
  String? get errorMessage => _errorMessage;
  String? get actionMessage => _actionMessage;

  /// Load project detail.
  Future<void> load(String name) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _project = await api.getProject(name);
    } catch (e) {
      _errorMessage = e.toString();
    }
    _isLoading = false;
    notifyListeners();
  }

  /// Start the project.
  Future<bool> start() async => _lifecycleAction(() => api.startProject(_project!.namespace));

  /// Stop the project.
  Future<bool> stop() async => _lifecycleAction(() => api.stopProject(_project!.namespace));

  /// Restart the project.
  Future<bool> restart() async => _lifecycleAction(() => api.restartProject(_project!.namespace));

  /// Delete the project permanently.
  Future<bool> delete() async {
    _isActionInProgress = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await api.deleteProject(_project!.namespace);
      _actionMessage = 'Project deleted';
      _isActionInProgress = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _isActionInProgress = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> _lifecycleAction(Future<Map<String, dynamic>> Function() action) async {
    if (_project == null) return false;
    _isActionInProgress = true;
    _errorMessage = null;
    _actionMessage = null;
    notifyListeners();

    try {
      final result = await action();
      _actionMessage = result['message'] ?? 'Done';
      _isActionInProgress = false;
      // Reload detail to reflect the new state
      await load(_project!.namespace);
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _isActionInProgress = false;
      notifyListeners();
      return false;
    }
  }
}
