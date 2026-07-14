import 'package:flutter/foundation.dart';
import '../core/api_endpoints.dart';

/// Manages fetching pod logs.
class LogsViewModel extends ChangeNotifier {
  final ApiEndpoints api;

  String _logs = '';
  bool _isLoading = false;
  String? _errorMessage;

  LogsViewModel({required this.api});

  String get logs => _logs;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// Fetch logs for a pod.
  Future<void> fetchLogs(String project, String pod, {int tailLines = 200}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _logs = await api.getLogs(project, pod, tailLines: tailLines);
    } catch (e) {
      _errorMessage = e.toString();
      _logs = '';
    }
    _isLoading = false;
    notifyListeners();
  }

  /// Clear logs.
  void clear() {
    _logs = '';
    _errorMessage = null;
    notifyListeners();
  }
}
