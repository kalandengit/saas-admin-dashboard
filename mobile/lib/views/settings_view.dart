import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../viewmodels/auth_viewmodel.dart';
import '../core/api_endpoints.dart';

/// Settings screen — cluster health, server info, logout.
class SettingsView extends StatefulWidget {
  const SettingsView({super.key});

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {
  Map<String, dynamic>? _health;
  bool _isChecking = false;

  Future<void> _checkHealth() async {
    setState(() => _isChecking = true);
    try {
      final api = context.read<ApiEndpoints>();
      final h = await api.health();
      setState(() {
        _health = {'status': h.status, 'cluster_connected': h.clusterConnected, 'node_count': h.nodeCount};
      });
    } catch (e) {
      setState(() => _health = {'error': e.toString()});
    }
    setState(() => _isChecking = false);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkHealth());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Cluster status card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Cluster Connection', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 12),
                  Consumer<AuthViewModel>(
                    builder: (context, auth, _) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Server: ${auth.serverUrl}', style: const TextStyle(fontSize: 14)),
                          Text('User: ${auth.client.username}', style: const TextStyle(fontSize: 14)),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  if (_isChecking)
                    const CircularProgressIndicator()
                  else if (_health != null)
                    Wrap(
                      spacing: 8,
                      children: [
                        Chip(
                          avatar: Icon(
                            _health!['cluster_connected'] == true ? Icons.check_circle : Icons.error,
                            size: 16,
                            color: _health!['cluster_connected'] == true ? Colors.green : Colors.red,
                          ),
                          label: Text(_health!['cluster_connected'] == true ? 'Connected' : 'Disconnected'),
                        ),
                        if (_health!['node_count'] != null)
                          Chip(label: Text('Nodes: ${_health!['node_count']}')),
                        if (_health!['error'] != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(_health!['error'], style: const TextStyle(color: Colors.red, fontSize: 12)),
                          ),
                      ],
                    ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: _checkHealth,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Recheck'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Logout
          Card(
            child: ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: const Text('Logout'),
              subtitle: const Text('Clear stored credentials'),
              onTap: () => context.read<AuthViewModel>().logout(),
            ),
          ),
          const SizedBox(height: 24),
          Text('SaaS Admin Dashboard v0.1.0',
              style: TextStyle(color: Colors.grey[500], fontSize: 12),
              textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

extension _WidgetExtension on Widget {
  Widget let(Widget Function(Widget) fn) => fn(this);
}
