import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../viewmodels/billing_viewmodel.dart';
import '../widgets/loading_indicator.dart';

/// Billing screen — shows current plan, available plans, upgrade/manage buttons.
class BillingView extends StatefulWidget {
  const BillingView({super.key});

  @override
  State<BillingView> createState() => _BillingViewState();
}

class _BillingViewState extends State<BillingView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<BillingViewModel>().load();
    });
  }

  Future<void> _launchUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<BillingViewModel>(
      builder: (context, vm, _) {
        return Scaffold(
          appBar: AppBar(title: const Text('Billing & Plans')),
          body: LoadingIndicator(
            isLoading: vm.isLoading,
            errorMessage: vm.errorMessage,
            onRetry: vm.load,
          ).let((widget) {
            if (widget is! SizedBox) return widget;

            final currentPlan = vm.currentPlan;

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Current plan card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.workspace_premium, color: Theme.of(context).colorScheme.primary),
                            const SizedBox(width: 8),
                            Text('Current Plan', style: const TextStyle(fontSize: 14, color: Colors.grey)),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(currentPlan.toUpperCase(),
                            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        if (vm.isActive)
                          const Chip(label: Text('Active'), backgroundColor: Colors.green)
                        else
                          const Chip(label: Text('Inactive'), backgroundColor: Colors.grey),
                        if (vm.isActive && currentPlan != 'free') ...[
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: vm.isRedirecting
                                ? null
                                : () async {
                                    final url = await vm.portal();
                                    if (url != null) _launchUrl(url);
                                  },
                            icon: const Icon(Icons.manage_accounts),
                            label: const Text('Manage Subscription'),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                // Plans
                const Text('Available Plans', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                const SizedBox(height: 12),
                ...vm.plans.map((plan) {
                  final planName = plan['plan'] as String;
                  final price = plan['price'] as String;
                  final maxProjects = plan['max_projects'] as int;
                  final maxReplicas = plan['max_replicas'] as int;
                  final isCurrent = planName == currentPlan;

                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(planName.toUpperCase(),
                                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                              if (isCurrent)
                                const Chip(label: Text('Current'), size: ChipSize.small)
                              else if (planName != 'free')
                                FilledButton(
                                  onPressed: vm.isRedirecting
                                      ? null
                                      : () async {
                                          final url = await vm.checkout(planName);
                                          if (url != null) _launchUrl(url);
                                        },
                                  child: const Text('Upgrade'),
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(price, style: TextStyle(fontSize: 24, color: Colors.grey[700])),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              const Icon(Icons.check, size: 16, color: Colors.green),
                              const SizedBox(width: 4),
                              Text(maxProjects >= 999 ? 'Unlimited projects' : '$maxProjects projects'),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(Icons.check, size: 16, color: Colors.green),
                              const SizedBox(width: 4),
                              Text('$maxReplicas replicas per project'),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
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
