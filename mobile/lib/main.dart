import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app.dart';
import 'core/theme.dart';
import 'core/secure_credentials.dart';
import 'core/api_client.dart';
import 'core/api_endpoints.dart';
import 'viewmodels/auth_viewmodel.dart';
import 'viewmodels/project_list_viewmodel.dart';
import 'viewmodels/project_detail_viewmodel.dart';
import 'viewmodels/create_project_viewmodel.dart';
import 'viewmodels/billing_viewmodel.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SaaSDashboardApp());
}

class SaaSDashboardApp extends StatelessWidget {
  const SaaSDashboardApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Core services (singletons)
        Provider<SecureCredentials>(create: (_) => SecureCredentials()),
        ProxyProvider<SecureCredentials, ApiClient>(
          update: (_, creds, __) => ApiClient(creds),
        ),
        ProxyProvider<ApiClient, ApiEndpoints>(
          update: (_, client, __) => ApiEndpoints(client),
        ),
        // View models
        ChangeNotifierProxyProvider2<SecureCredentials, ApiClient, AuthViewModel>(
          create: (context) => AuthViewModel(
            creds: context.read<SecureCredentials>(),
            client: context.read<ApiClient>(),
          ),
          update: (_, creds, client, __) => AuthViewModel(creds: creds, client: client),
        ),
        ChangeNotifierProxyProvider<ApiEndpoints, ProjectListViewModel>(
          create: (context) => ProjectListViewModel(
            api: context.read<ApiEndpoints>(),
          ),
          update: (_, api, __) => ProjectListViewModel(api: api),
        ),
        ChangeNotifierProxyProvider<ApiEndpoints, ProjectDetailViewModel>(
          create: (context) => ProjectDetailViewModel(
            api: context.read<ApiEndpoints>(),
          ),
          update: (_, api, __) => ProjectDetailViewModel(api: api),
        ),
        ChangeNotifierProxyProvider<ApiEndpoints, CreateProjectViewModel>(
          create: (context) => CreateProjectViewModel(
            api: context.read<ApiEndpoints>(),
          ),
          update: (_, api, __) => CreateProjectViewModel(api: api),
        ),
        ChangeNotifierProxyProvider<ApiEndpoints, BillingViewModel>(
          create: (context) => BillingViewModel(
            api: context.read<ApiEndpoints>(),
          ),
          update: (_, api, __) => BillingViewModel(api: api),
        ),
      ],
      child: MaterialApp(
        title: 'SaaS Admin',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        home: const AppRoot(),
      ),
    );
  }
}
