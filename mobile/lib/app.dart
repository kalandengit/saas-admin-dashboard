import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'viewmodels/auth_viewmodel.dart';
import 'views/login_view.dart';
import 'views/dashboard_view.dart';

/// Root widget — acts as an auth gate.
/// Shows LoginView if not authenticated, DashboardView if authenticated.
class AppRoot extends StatelessWidget {
  const AppRoot({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthViewModel>(
      builder: (context, auth, _) {
        // Initialize auth state on first build
        if (!auth.initialized) {
          auth.init();
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        if (auth.isAuthenticated) {
          return const DashboardView();
        }
        return const LoginView();
      },
    );
  }
}
