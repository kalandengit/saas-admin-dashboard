import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../viewmodels/project_list_viewmodel.dart';
import '../viewmodels/auth_viewmodel.dart';
import '../widgets/project_card.dart';
import '../widgets/loading_indicator.dart';
import 'project_detail_view.dart';
import 'create_project_view.dart';
import 'settings_view.dart';
import 'billing_view.dart';

/// Dashboard screen — project list with status badges, pull-to-refresh, auto-poll.
class DashboardView extends StatefulWidget {
  const DashboardView({super.key});

  @override
  State<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends State<DashboardView> {
  @override
  void initState() {
    super.initState();
    // Start polling after first frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final vm = context.read<ProjectListViewModel>();
      vm.refresh();
      vm.startPolling();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Projects'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'New Project',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CreateProjectView()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.credit_card),
            tooltip: 'Billing',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const BillingView()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: 'Settings',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsView()),
            ),
          ),
        ],
      ),
      body: Consumer<ProjectListViewModel>(
        builder: (context, vm, _) {
          return RefreshIndicator(
            onRefresh: vm.refresh,
            child: Column(
              children: [
                // Summary bar
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  color: Theme.of(context).colorScheme.surfaceContainerHighest.withOpacity(0.3),
                  child: Text(
                    '${vm.projects.length} total · ${vm.runningCount} running · ${vm.stoppedCount} stopped',
                    style: TextStyle(fontSize: 13, color: Colors.grey[700]),
                  ),
                ),
                // Loading / error / list
                Expanded(
                  child: LoadingIndicator(
                    isLoading: vm.isLoading && vm.projects.isEmpty,
                    errorMessage: vm.errorMessage,
                    onRetry: vm.refresh,
                  ).let((widget) {
                    if (widget is! SizedBox) return widget;
                    // List
                    return ListView.builder(
                      itemCount: vm.projects.length,
                      itemBuilder: (context, index) {
                        final project = vm.projects[index];
                        return ProjectCard(
                          project: project,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ProjectDetailView(namespace: project.namespace),
                            ),
                          ),
                        );
                      },
                    );
                  }),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// Helper extension to make the conditional widget cleaner
extension WidgetExtension on Widget {
  Widget let(Widget Function(Widget) fn) => fn(this);
}
