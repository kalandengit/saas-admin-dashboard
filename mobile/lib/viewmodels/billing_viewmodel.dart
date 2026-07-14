import 'package:flutter/foundation.dart';
import '../core/api_endpoints.dart';

/// Manages billing/subscription state for the mobile app.
class BillingViewModel extends ChangeNotifier {
  final ApiEndpoints api;

  Map<String, dynamic>? _status;
  List<Map<String, dynamic>> _plans = [];
  bool _isLoading = false;
  bool _isRedirecting = false;
  String? _errorMessage;

  BillingViewModel({required this.api});

  Map<String, dynamic>? get status => _status;
  List<Map<String, dynamic>> get plans => _plans;
  bool get isLoading => _isLoading;
  bool get isRedirecting => _isRedirecting;
  String? get errorMessage => _errorMessage;

  String get currentPlan => _status?['plan'] ?? 'free';
  bool get isActive => (_status?['status'] ?? 'inactive') == 'active';

  /// Load billing status + plans.
  Future<void> load() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // Fetch status and plans in parallel
      final results = await Future.wait([
        _fetchStatus(),
        _fetchPlans(),
      ]);
      _status = results[0] as Map<String, dynamic>?;
      _plans = results[1] as List<Map<String, dynamic>>;
    } catch (e) {
      _errorMessage = e.toString();
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<Map<String, dynamic>?> _fetchStatus() async {
    try {
      return await api.getBillingStatus();
    } catch (_) {
      return null; // status is optional — may not be configured
    }
  }

  Future<List<Map<String, dynamic>>> _fetchPlans() async {
    final result = await api.getPlans();
    return (result as List).map((e) => e as Map<String, dynamic>).toList();
  }

  /// Create a checkout session for a plan. Returns the checkout URL.
  Future<String?> checkout(String plan) async {
    _isRedirecting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await api.createCheckout(plan);
      _isRedirecting = false;
      notifyListeners();
      return result['checkout_url'] as String?;
    } catch (e) {
      _errorMessage = e.toString();
      _isRedirecting = false;
      notifyListeners();
      return null;
    }
  }

  /// Create a customer portal session. Returns the portal URL.
  Future<String?> portal() async {
    _isRedirecting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await api.createPortal();
      _isRedirecting = false;
      notifyListeners();
      return result['portal_url'] as String?;
    } catch (e) {
      _errorMessage = e.toString();
      _isRedirecting = false;
      notifyListeners();
      return null;
    }
  }
}
