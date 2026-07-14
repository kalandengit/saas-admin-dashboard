import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../viewmodels/logs_viewmodel.dart';
import '../widgets/loading_indicator.dart';

/// Logs viewer screen — shows pod logs in a monospace scrolling view.
class LogsView extends StatefulWidget {
  final String namespace;
  final String podName;

  const LogsView({super.key, required this.namespace, required this.podName});

  @override
  State<LogsView> createState() => _LogsViewState();
}

class _LogsViewState extends State<LogsView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<LogsViewModel>().fetchLogs(widget.namespace, widget.podName);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<LogsViewModel>(
      builder: (context, vm, _) {
        return Scaffold(
          appBar: AppBar(
            title: Text(widget.podName, style: const TextStyle(fontSize: 14)),
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: () => vm.fetchLogs(widget.namespace, widget.podName),
                tooltip: 'Refresh',
              ),
            ],
          ),
          body: LoadingIndicator(
            isLoading: vm.isLoading,
            errorMessage: vm.errorMessage,
            onRetry: () => vm.fetchLogs(widget.namespace, widget.podName),
          ).let((widget) {
            if (widget is! SizedBox) return widget;
            return Container(
              color: Colors.black87,
              child: SingleChildScrollView(
                scrollDirection: Axis.vertical,
                padding: const EdgeInsets.all(12),
                child: SelectableText(
                  vm.logs.isEmpty ? '(no logs)' : vm.logs,
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 12,
                    color: Colors.green,
                    height: 1.4,
                  ),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}

extension _WidgetExtension on Widget {
  Widget let(Widget Function(Widget) fn) => fn(this);
}
