import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../viewmodels/project_detail_viewmodel.dart';
import '../widgets/status_chip.dart';
import '../widgets/lifecycle_buttons.dart';
import '../widgets/pod_table.dart';
import '../widgets/loading_indicator.dart';
import '../models/service_info.dart';
import 'config_editor_view.dart';
import 'logs_view.dart';

/// Project detail screen — tabs: Pods, Services, Config, Logs.
class ProjectDetailView extends StatefulWidget {
  final String namespace;

  const ProjectDetailView({super.key, required this.namespace});

  @override
  State<ProjectDetailView> createState() => _ProjectDetailViewState();
}

class _ProjectDetailViewState extends State<ProjectDetailView> with TickerProviderStateMixin {
  late TabController _tabController;
  bool _deleteConfirmOpen = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ProjectDetailViewModel>().load(widget.namespace);
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ProjectDetailViewModel>(
      builder: (context, vm, _) {
        final project = vm.project;
        return Scaffold(
          appBar: AppBar(
            title: Text(project?.name ?? widget.namespace),
            bottom: project == null
                ? null
                : TabBar(
                    controller: _tabController,
                    tabs: const [
                      Tab(icon: Icon(Icons.podcasts), text: 'Pods'),
                      Tab(icon: Icon(Icons.miscellaneous_services), text: 'Services'),
                      Tab(icon: Icon(Icons.settings_applications), text: 'Config'),
                      Tab(icon: Icon(Icons.terminal), text: 'Logs'),
                    ],
                  ),
          ),
          body: LoadingIndicator(
            isLoading: vm.isLoading,
            errorMessage: vm.errorMessage,
            onRetry: () => vm.load(widget.namespace),
          ).let((widget) {
            if (widget is! SizedBox) return widget;
            if (project == null) return const Center(child: Text('No data'));

            return Column(
              children: [
                // Status header
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          StatusChip(status: project.status),
                          const Spacer(),
                          if (project.nodePort != null)
                            Chip(
                              avatar: const Icon(Icons.public, size: 16),
                              label: Text(':${project.nodePort}'),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      LifecycleButtons(
                        isRunning: project.status == 'running',
                        isActionInProgress: vm.isActionInProgress,
                        onStart: () => vm.start(),
                        onStop: () => vm.stop(),
                        onRestart: () => vm.restart(),
                        onDelete: () => _showDeleteConfirm(context, vm),
                      ),
                      if (vm.actionMessage != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(vm.actionMessage!,
                              style: TextStyle(color: Colors.green[700], fontSize: 13)),
                        ),
                    ],
                  ),
                ),
                // Tab content
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      PodTable(pods: project.pods),
                      _ServicesTab(services: project.services),
                      _ConfigTab(configmaps: project.configmaps, namespace: project.namespace),
                      _LogsTab(pods: project.pods, namespace: project.namespace),
                    ],
                  ),
                ),
              ],
            );
          }),
        );
      },
    );
  }

  void _showDeleteConfirm(BuildContext context, ProjectDetailViewModel vm) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete "${widget.namespace}"?'),
        content: const Text('This will permanently delete the namespace and ALL resources. This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              Navigator.pop(ctx);
              final success = await vm.delete();
              if (success && context.mounted) Navigator.pop(context);
            },
            child: const Text('Delete permanently'),
          ),
        ],
      ),
    );
  }
}

class _ServicesTab extends StatelessWidget {
  final List<ServiceInfo> services;
  const _ServicesTab({required this.services});

  @override
  Widget build(BuildContext context) {
    if (services.isEmpty) return const Center(child: Text('No services'));
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: services.length,
      itemBuilder: (context, i) {
        final s = services[i];
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            title: Text(s.name, style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text('${s.type} · ${s.clusterIp}'),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: s.ports.map((p) => Text(p, style: const TextStyle(fontSize: 12))).toList(),
            ),
          ),
        );
      },
    );
  }
}

class _ConfigTab extends StatelessWidget {
  final List<String> configmaps;
  final String namespace;
  const _ConfigTab({required this.configmaps, required this.namespace});

  @override
  Widget build(BuildContext context) {
    if (configmaps.isEmpty) return const Center(child: Text('No ConfigMaps'));
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: configmaps.length,
      itemBuilder: (context, i) => Card(
        margin: const EdgeInsets.only(bottom: 8),
        child: ListTile(
          leading: const Icon(Icons.description),
          title: Text(configmaps[i]),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.push(context, MaterialPageRoute(
            builder: (_) => ConfigEditorView(namespace: namespace, configmap: configmaps[i]),
          )),
        ),
      ),
    );
  }
}

class _LogsTab extends StatelessWidget {
  final List pods;
  final String namespace;
  const _LogsTab({required this.pods, required this.namespace});

  @override
  Widget build(BuildContext context) {
    if (pods.isEmpty) return const Center(child: Text('No pods'));
    final podList = pods.map((p) => p.name as String).toList();
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: podList.length,
      itemBuilder: (context, i) => Card(
        margin: const EdgeInsets.only(bottom: 8),
        child: ListTile(
          leading: const Icon(Icons.terminal),
          title: Text(podList[i], style: const TextStyle(fontSize: 13)),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.push(context, MaterialPageRoute(
            builder: (_) => LogsView(namespace: namespace, podName: podList[i]),
          )),
        ),
      ),
    );
  }
}

// Reuse the extension from dashboard_view
extension _WidgetExtension on Widget {
  Widget let(Widget Function(Widget) fn) => fn(this);
}
