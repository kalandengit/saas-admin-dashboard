import 'package:flutter/foundation.dart';
import '../core/api_endpoints.dart';

/// Manages reading and editing a project's ConfigMap.
class ConfigEditorViewModel extends ChangeNotifier {
  final ApiEndpoints api;

  Map<String, String> _configData = {};
  bool _isLoading = false;
  bool _isSaving = false;
  String? _errorMessage;
  String? _successMessage;

  ConfigEditorViewModel({required this.api});

  Map<String, String> get configData => _configData;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;
  String? get successMessage => _successMessage;

  /// Load a ConfigMap.
  Future<void> load(String project, String configmap) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await api.getConfig(project, configmap);
      final data = result['data'] as Map<String, dynamic>?;
      _configData = data?.map((k, v) => MapEntry(k, v.toString())) ?? {};
    } catch (e) {
      _errorMessage = e.toString();
    }
    _isLoading = false;
    notifyListeners();
  }

  /// Update a single key's value.
  void updateKey(String key, String value) {
    _configData[key] = value;
    notifyListeners();
  }

  /// Add a new key.
  void addKey(String key, String value) {
    _configData[key] = value;
    notifyListeners();
  }

  /// Remove a key.
  void removeKey(String key) {
    _configData.remove(key);
    notifyListeners();
  }

  /// Save the ConfigMap.
  Future<bool> save(String project, String configmap) async {
    _isSaving = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    try {
      final result = await api.updateConfig(project, configmap, _configData);
      _successMessage = result['message'] ?? 'ConfigMap updated';
      _isSaving = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _isSaving = false;
      notifyListeners();
      return false;
    }
  }
}
