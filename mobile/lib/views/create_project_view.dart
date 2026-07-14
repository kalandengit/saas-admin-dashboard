import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../viewmodels/create_project_viewmodel.dart';

/// Create project screen — form with name, image, port, NodePort, replicas, env vars.
class CreateProjectView extends StatefulWidget {
  const CreateProjectView({super.key});

  @override
  State<CreateProjectView> createState() => _CreateProjectViewState();
}

class _CreateProjectViewState extends State<CreateProjectView> {
  final _formKey = GlobalKey<FormState>();

  @override
  Widget build(BuildContext context) {
    return Consumer<CreateProjectViewModel>(
      builder: (context, vm, _) {
        return Scaffold(
          appBar: AppBar(title: const Text('New Project')),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Error / success messages
                  if (vm.errorMessage != null)
                    Container(
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(color: Colors.red.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                      child: Text(vm.errorMessage!, style: const TextStyle(color: Colors.red)),
                    ),
                  if (vm.successMessage != null)
                    Container(
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(color: Colors.green.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                      child: Text(vm.successMessage!, style: TextStyle(color: Colors.green[800])),
                    ),
                  TextFormField(
                    decoration: const InputDecoration(labelText: 'Project name (namespace)', border: OutlineInputBorder(), hintText: 'my-app'),
                    onChanged: vm.setName,
                    validator: (_) => vm.validate(),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    decoration: const InputDecoration(labelText: 'Container image', border: OutlineInputBorder(), hintText: 'my-registry/my-app:latest'),
                    onChanged: vm.setImage,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(child: TextFormField(
                        decoration: const InputDecoration(labelText: 'Port', border: OutlineInputBorder()),
                        keyboardType: TextInputType.number,
                        initialValue: '8080',
                        onChanged: (v) => vm.setPort(int.tryParse(v) ?? 8080),
                      )),
                      const SizedBox(width: 8),
                      Expanded(child: TextFormField(
                        decoration: const InputDecoration(labelText: 'NodePort', border: OutlineInputBorder()),
                        keyboardType: TextInputType.number,
                        initialValue: '30084',
                        onChanged: (v) => vm.setNodePort(int.tryParse(v) ?? 30084),
                      )),
                      const SizedBox(width: 8),
                      Expanded(child: TextFormField(
                        decoration: const InputDecoration(labelText: 'Replicas', border: OutlineInputBorder()),
                        keyboardType: TextInputType.number,
                        initialValue: '1',
                        onChanged: (v) => vm.setReplicas(int.tryParse(v) ?? 1),
                      )),
                    ],
                  ),
                  const SizedBox(height: 24),
                  const Text('Environment variables (KEY=value per line)', style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  TextFormField(
                    decoration: const InputDecoration(border: OutlineInputBorder(), hintText: 'DB_HOST=postgres\nDB_PORT=5432'),
                    maxLines: 4,
                    onChanged: vm.setEnvText,
                  ),
                  const SizedBox(height: 16),
                  const Text('Secret variables (KEY=value per line)', style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  TextFormField(
                    decoration: const InputDecoration(border: OutlineInputBorder(), hintText: 'API_KEY=replace-me\nJWT_SECRET=replace-me'),
                    maxLines: 4,
                    onChanged: vm.setSecretText,
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: vm.isSubmitting
                          ? null
                          : () async {
                              final success = await vm.submit();
                              if (success && context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(vm.successMessage ?? 'Created')));
                                Navigator.pop(context);
                              }
                            },
                      icon: vm.isSubmitting
                          ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.add),
                      label: const Text('Create Project'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
