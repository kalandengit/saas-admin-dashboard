import 'package:flutter/foundation.dart';
import '../core/api_endpoints.dart';
import '../models/create_project_request.dart';

/// Manages the create-project form state + submission.
class CreateProjectViewModel extends ChangeNotifier {
  final ApiEndpoints api;

  // Form fields
  String _name = '';
  String _image = '';
  int _port = 8080;
  int _nodePort = 30084;
  int _replicas = 1;
  String _envText = '';
  String _secretText = '';

  bool _isSubmitting = false;
  String? _errorMessage;
  String? _successMessage;

  CreateProjectViewModel({required this.api});

  // Getters
  String get name => _name;
  String get image => _image;
  int get port => _port;
  int get nodePort => _nodePort;
  int get replicas => _replicas;
  String get envText => _envText;
  String get secretText => _secretText;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;
  String? get successMessage => _successMessage;

  // Setters
  void setName(String v) => _name = v;
  void setImage(String v) => _image = v;
  void setPort(int v) => _port = v;
  void setNodePort(int v) => _nodePort = v;
  void setReplicas(int v) => _replicas = v;
  void setEnvText(String v) => _envText = v;
  void setSecretText(String v) => _secretText = v;

  /// Validate the form. Returns null if valid, or an error message.
  String? validate() {
    if (_name.length < 2) return 'Name must be at least 2 characters';
    if (!RegExp(r'^[a-z0-9]([-a-z0-9]*[a-z0-9])?$').hasMatch(_name)) {
      return 'Name must be lowercase alphanumeric with hyphens';
    }
    if (_image.isEmpty) return 'Container image is required';
    if (_port < 1 || _port > 65535) return 'Port must be 1-65535';
    if (_nodePort < 30000 || _nodePort > 32767) return 'NodePort must be 30000-32767';
    if (_replicas < 1 || _replicas > 10) return 'Replicas must be 1-10';
    return null;
  }

  /// Parse KEY=value lines into a map.
  Map<String, String> _parseEnv(String text) {
    final result = <String, String>{};
    for (final line in text.split('\n')) {
      final trimmed = line.trim();
      if (trimmed.isEmpty || trimmed.startsWith('#')) continue;
      final idx = trimmed.indexOf('=');
      if (idx > 0) {
        result[trimmed.substring(0, idx).trim()] = trimmed.substring(idx + 1).trim();
      }
    }
    return result;
  }

  /// Submit the form. Returns true on success.
  Future<bool> submit() async {
    final validationError = validate();
    if (validationError != null) {
      _errorMessage = validationError;
      notifyListeners();
      return false;
    }

    _isSubmitting = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    try {
      final req = CreateProjectRequest(
        name: _name,
        image: _image,
        port: _port,
        nodePort: _nodePort,
        replicas: _replicas,
        envVars: _parseEnv(_envText),
        secretVars: _parseEnv(_secretText),
      );
      final result = await api.createProject(req);
      _successMessage = result['message'] ?? 'Project created';
      _isSubmitting = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _isSubmitting = false;
      notifyListeners();
      return false;
    }
  }

  /// Reset the form.
  void reset() {
    _name = '';
    _image = '';
    _port = 8080;
    _nodePort = 30084;
    _replicas = 1;
    _envText = '';
    _secretText = '';
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();
  }
}
