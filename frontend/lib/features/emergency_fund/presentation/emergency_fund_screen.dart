import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/colors.dart';
import '../data/emergency_fund_repository.dart';
import '../../dashboard/data/dashboard_repository.dart';

class EmergencyFundScreen extends ConsumerStatefulWidget {
  const EmergencyFundScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<EmergencyFundScreen> createState() => _EmergencyFundScreenState();
}

class _EmergencyFundScreenState extends ConsumerState<EmergencyFundScreen> {
  final _targetController = TextEditingController();
  final _currentController = TextEditingController();
  final _contributionController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  bool _initialized = false;

  @override
  void dispose() {
    _targetController.dispose();
    _currentController.dispose();
    _contributionController.dispose();
    super.dispose();
  }

  void _save() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);
      
      final target = double.parse(_targetController.text);
      final current = double.parse(_currentController.text);
      final contribution = double.parse(_contributionController.text);
      
      final success = await ref.read(emergencyFundRepositoryProvider).updateEmergencyFund(
            target,
            current,
            contribution,
          );
      
      setState(() => _isLoading = false);
      
      if (success && mounted) {
        ref.invalidate(dashboardMetricsProvider);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Savings planner updated'), backgroundColor: AppColors.success),
        );
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to update planner'), backgroundColor: AppColors.danger),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final metricsAsync = ref.watch(dashboardMetricsProvider);
    final formatCurrency = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

    return Scaffold(
      body: metricsAsync.when(
        data: (metrics) {
          // Initialize controllers with loaded values once
          if (!_initialized) {
            final ef = metrics.emergencyFund;
            _targetController.text = ef.targetAmount.toStringAsFixed(0);
            _currentController.text = ef.currentAmount.toStringAsFixed(0);
            _contributionController.text = ef.monthlyContribution.toStringAsFixed(0);
            _initialized = true;
          }

          final ef = metrics.emergencyFund;
          final remaining = ef.targetAmount - ef.currentAmount;
          
          // Timeline calculation
          String timelineText = '';
          if (remaining <= 0) {
            timelineText = 'Congratulations! You have met your emergency savings goal.';
          } else if (ef.monthlyContribution > 0) {
            final months = (remaining / ef.monthlyContribution).ceil();
            timelineText = 'At your current pace of ${formatCurrency.format(ef.monthlyContribution)}/mo, you will achieve your target in **$months months**.';
          } else {
            timelineText = 'Set a monthly savings contribution below to calculate your timeline.';
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Progress Card
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Savings Progress', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                              Text(
                                '${ef.progressPercentage.toStringAsFixed(1)}%',
                                style: const TextStyle(color: AppColors.success, fontWeight: FontWeight.bold),
                              )
                            ],
                          ),
                          const SizedBox(height: 12),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: ef.progressPercentage / 100,
                              minHeight: 8,
                              backgroundColor: AppColors.secondaryCard,
                              valueColor: const AlwaysStoppedAnimation(AppColors.success),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Saved', style: TextStyle(color: AppColors.textMuted, fontSize: 11)),
                                  Text(formatCurrency.format(ef.currentAmount), style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                                ],
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  const Text('Target', style: TextStyle(color: AppColors.textMuted, fontSize: 11)),
                                  Text(formatCurrency.format(ef.targetAmount), style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  // Savings timeline recommendation card
                  Card(
                    color: AppColors.secondaryCard,
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Row(
                        children: [
                          const Icon(Icons.wb_sunny_outlined, color: AppColors.warning, size: 24),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Savings Recommendation', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                                const SizedBox(height: 4),
                                Text(
                                  timelineText.replaceAll('**', ''),
                                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 12, height: 1.4),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  
                  // Goal Adjustments Title
                  Text('Adjust Planner Goals', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 16)),
                  const SizedBox(height: 16),
                  
                  // Target amount field
                  TextFormField(
                    controller: _targetController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Target Amount (₹)',
                      prefixIcon: Icon(Icons.flag_outlined, color: AppColors.textMuted),
                    ),
                    validator: (val) => val == null || double.tryParse(val) == null ? 'Enter a valid amount' : null,
                  ),
                  const SizedBox(height: 16),
                  
                  // Current amount field
                  TextFormField(
                    controller: _currentController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Current Savings (₹)',
                      prefixIcon: Icon(Icons.savings_outlined, color: AppColors.textMuted),
                    ),
                    validator: (val) => val == null || double.tryParse(val) == null ? 'Enter a valid amount' : null,
                  ),
                  const SizedBox(height: 16),
                  
                  // Monthly contribution field
                  TextFormField(
                    controller: _contributionController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Monthly Savings Target (₹/mo)',
                      prefixIcon: Icon(Icons.add_chart_rounded, color: AppColors.textMuted),
                    ),
                    validator: (val) => val == null || double.tryParse(val) == null ? 'Enter a valid amount' : null,
                  ),
                  const SizedBox(height: 24),
                  
                  // Save Button
                  ElevatedButton(
                    onPressed: _isLoading ? null : _save,
                    child: _isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation(Colors.white)),
                          )
                        : const Text('Save Changes'),
                  ),
                ],
              ),
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primaryAccent)),
        error: (err, stack) => Center(child: Text('Error loading data: $err')),
      ),
    );
  }
}
