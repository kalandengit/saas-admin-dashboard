import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../viewmodels/config_editor_viewmodel.dart';

/// Config editor screen — read/edit ConfigMap key-values.
class ConfigEditorView extends StatefulWidget {
  final String namespace;
  final String configmap;

  const ConfigEditorView({super.key, required this.namespace, required this.configmap});

  @override
  State<ConfigEditorView> createState() => _ConfigEditorViewState();
}

class _ConfigEditorViewState extends State<ConfigEditorView> {
  final Map<String, TextEditingController> _controllers = {};
  final _newKeyController = TextEditingController();
  final _newValueController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ConfigEditorViewModel>().load(widget.namespace, widget.configmap);
    });
  }

  @override
  void dispose() {
    for (final c in _controllers.values) c.dispose();
    _newKeyController.dispose();
    _newValueController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ConfigEditorViewModel>(
      builder: (context, vm, _) {
        return Scaffold(
          appBar: AppBar(
            title: Text(widget.configmap),
            actions: [
              IconButton(
                icon: vm.isSaving ? const CircularProgressIndicator(strokeWidth: 2) : const Icon(Icons.save),
                onPressed: vm.isSaving ? null : () => vm.save(widget.namespace, widget.configmap),
                tooltip: 'Save',
              ),
            ],
          ),
          body: vm.isLoading
              ? const Center(child: CircularProgressIndicator())
              : vm.errorMessage != null
                  ? Center(child: Text(vm.errorMessage!, style: const TextStyle(color: Colors.red)))
                  : ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        // Existing keys
                        ...vm.configData.entries.map((entry) {
                          _controllers.putIfAbsent(entry.key, () => TextEditingController(text: entry.value));
                          _controllers[entry.key]!.text = entry.value;
                          return Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Row(
                                children: [
                                  Expanded(
                                    flex: 2,
                                    child: Text(entry.key, style: const TextStyle(fontWeight: FontWeight.w600)),
                                  ),
                                  Expanded(
                                    flex: 3,
                                    child: TextField(
                                      controller: _controllers[entry.key],
                                      decoration: const InputDecoration(isDense: true, border: OutlineInputBorder()),
                                      onChanged: (v) => vm.updateKey(entry.key, v),
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                                    onPressed: () => vm.removeKey(entry.key),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                        // Add new key
                        const Divider(height: 32),
                        const Text('Add new key', style: TextStyle(fontWeight: FontWeight.w600)),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(flex: 2, child: TextField(controller: _newKeyController, decoration: const InputDecoration(labelText: 'Key', isDense: true, border: OutlineInputBorder()))),
                            const SizedBox(width: 8),
                            Expanded(flex: 3, child: TextField(controller: _newValueController, decoration: const InputDecoration(labelText: 'Value', isDense: true, border: OutlineInputBorder()))),
                            IconButton(
                              icon: const Icon(Icons.add_circle, color: Colors.blue),
                              onPressed: () {
                                if (_newKeyController.text.isNotEmpty) {
                                  vm.addKey(_newKeyController.text, _newValueController.text);
                                  _newKeyController.clear();
                                  _newValueController.clear();
                                }
                              },
                            ),
                          ],
                        ),
                        if (vm.successMessage != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 16),
                            child: Text(vm.successMessage!, style: TextStyle(color: Colors.green[700])),
                          ),
                      ],
                    ),
        );
      },
    );
  }
}
