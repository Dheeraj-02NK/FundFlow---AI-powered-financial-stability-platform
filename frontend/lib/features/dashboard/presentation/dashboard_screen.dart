import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/colors.dart';
import '../data/dashboard_repository.dart';
import '../domain/dashboard_metrics.dart';
import '../../income/presentation/add_income_sheet.dart';
import '../../expense/presentation/add_expense_sheet.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final metricsAsync = ref.watch(dashboardMetricsProvider);

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(dashboardMetricsProvider.future),
        color: AppColors.primaryAccent,
        backgroundColor: AppColors.card,
        child: metricsAsync.when(
          data: (metrics) => SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildGuidedNextSteps(context, metrics),
                const SizedBox(height: 20),
                _buildStabilityScoreSection(context, metrics),
                const SizedBox(height: 20),
                _buildQuickActions(context, ref),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(child: _buildRunwayCard(context, metrics)),
                    const SizedBox(width: 16),
                    Expanded(child: _buildEmergencyFundCard(context, metrics)),
                  ],
                ),
                const SizedBox(height: 24),
                _buildChartSection(context, metrics),
                const SizedBox(height: 24),
              ],
            ),
          ),
          loading: () => const Center(
            child: CircularProgressIndicator(color: AppColors.primaryAccent),
          ),
          error: (err, stack) => Center(
            child: Text(
              'Error loading dashboard: $err',
              style: const TextStyle(color: AppColors.danger),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGuidedNextSteps(BuildContext context, DashboardMetrics metrics) {
    String message = '';
    IconData icon = Icons.info_outline;
    Color color = AppColors.primaryAccent;

    if (metrics.monthlyAverage == 0 && metrics.chartData.isEmpty) {
      message = "Welcome to FlowFund! Let's get started by adding your first income.";
      icon = Icons.waving_hand_rounded;
    } else if (metrics.emergencyFund.targetAmount == 0) {
      message = "Set up an emergency fund goal to build a financial safety net against income drops.";
      icon = Icons.security_rounded;
      color = AppColors.warning;
    } else if (metrics.emergencyFund.progressPercentage < 50) {
      message = "You're building your safety net. Keep contributing to your emergency fund!";
      icon = Icons.trending_up_rounded;
    } else if (metrics.riskLevel == 'High') {
      message = "Your income volatility is high. Try saving more this month to increase your runway.";
      icon = Icons.warning_amber_rounded;
      color = AppColors.danger;
    } else {
      message = "You're on track! Review your cash flow and keep up the good work.";
      icon = Icons.check_circle_outline_rounded;
      color = AppColors.success;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withAlpha(25),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withAlpha(76)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'What Should I Do Next?',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  message,
                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 13, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStabilityScoreSection(BuildContext context, DashboardMetrics metrics) {
    Color riskColor;
    if (metrics.riskLevel == 'Low') {
      riskColor = AppColors.success;
    } else if (metrics.riskLevel == 'Medium') {
      riskColor = AppColors.warning;
    } else {
      riskColor = AppColors.danger;
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Row(
          children: [
            // Stability Radial Gauge
            Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  height: 90,
                  width: 90,
                  child: CircularProgressIndicator(
                    value: metrics.stabilityScore / 100,
                    strokeWidth: 8,
                    backgroundColor: AppColors.secondaryCard,
                    valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primaryAccent),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      metrics.stabilityScore.toStringAsFixed(0),
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            height: 1,
                          ),
                    ),
                    const Text(
                      'Score',
                      style: TextStyle(
                        fontSize: 10,
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(width: 24),
            // Volatility & Risk Analysis
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Stability Engine',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 18),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Text('Income Volatility: ', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                      Text(
                        '${metrics.volatilityScore.toStringAsFixed(0)}%',
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Text('Irregularity Risk: ', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: riskColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          metrics.riskLevel.toUpperCase(),
                          style: TextStyle(
                            color: riskColor,
                            fontWeight: FontWeight.w800,
                            fontSize: 10,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActions(BuildContext context, WidgetRef ref) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () {
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                backgroundColor: AppColors.card,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                ),
                builder: (context) => const AddIncomeSheet(),
              ).then((value) {
                if (value == true) {
                  // ignore: unused_result
                  ref.refresh(dashboardMetricsProvider);
                }
              });
            },
            icon: const Icon(Icons.add, color: AppColors.success, size: 18),
            label: const Text('Add Income', style: TextStyle(color: Colors.white, fontSize: 14)),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              side: const BorderSide(color: AppColors.border),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () {
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                backgroundColor: AppColors.card,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                ),
                builder: (context) => const AddExpenseSheet(),
              ).then((value) {
                if (value == true) {
                  // ignore: unused_result
                  ref.refresh(dashboardMetricsProvider);
                }
              });
            },
            icon: const Icon(Icons.remove, color: AppColors.danger, size: 18),
            label: const Text('Add Expense', style: TextStyle(color: Colors.white, fontSize: 14)),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              side: const BorderSide(color: AppColors.border),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRunwayCard(BuildContext context, DashboardMetrics metrics) {
    return Card(
      color: AppColors.secondaryCard,
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.av_timer_rounded, color: AppColors.primaryAccent, size: 24),
            const SizedBox(height: 12),
            const Text(
              'Cash Runway',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 4),
            Text(
              '${metrics.runwayMonths.toStringAsFixed(1)} mos',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              metrics.runwayMonths >= 6.0
                  ? 'Excellent buffer'
                  : metrics.runwayMonths >= 3.0
                      ? 'Healthy buffer'
                      : 'Critical: Save more',
              style: TextStyle(
                color: metrics.runwayMonths >= 3.0 ? AppColors.textMuted : AppColors.danger,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmergencyFundCard(BuildContext context, DashboardMetrics metrics) {
    final ef = metrics.emergencyFund;
    return Card(
      color: AppColors.secondaryCard,
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.security_rounded, color: AppColors.success, size: 24),
            const SizedBox(height: 12),
            const Text(
              'Emergency Fund',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 4),
            Text(
              '${ef.progressPercentage.toStringAsFixed(0)}%',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                  ),
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: ef.progressPercentage / 100,
                minHeight: 4,
                backgroundColor: AppColors.border,
                valueColor: const AlwaysStoppedAnimation<Color>(AppColors.success),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChartSection(BuildContext context, DashboardMetrics metrics) {
    final chartPoints = metrics.chartData;
    if (chartPoints.isEmpty) return const SizedBox.shrink();

    // Map month names
    final formatInput = DateFormat('yyyy-MM');
    final formatOutput = DateFormat('MMM');

    List<FlSpot> incomeSpots = [];
    List<FlSpot> expenseSpots = [];

    for (int i = 0; i < chartPoints.length; i++) {
      incomeSpots.add(FlSpot(i.toDouble(), chartPoints[i].income));
      expenseSpots.add(FlSpot(i.toDouble(), chartPoints[i].expense));
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Cash Flow History',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 16),
                ),
                Row(
                  children: [
                    _buildLegendItem('Income', AppColors.primaryAccent),
                    const SizedBox(width: 12),
                    _buildLegendItem('Expenses', AppColors.textMuted),
                  ],
                )
              ],
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 180,
              child: LineChart(
                LineChartData(
                  gridData: const FlGridData(show: false),
                  titlesData: FlTitlesData(
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (val, meta) {
                          int index = val.toInt();
                          if (index >= 0 && index < chartPoints.length) {
                            try {
                              final date = formatInput.parse(chartPoints[index].month);
                              return Text(
                                formatOutput.format(date),
                                style: const TextStyle(color: AppColors.textMuted, fontSize: 10),
                              );
                            } catch (e) {
                              return Text(chartPoints[index].month, style: const TextStyle(color: AppColors.textMuted, fontSize: 10));
                            }
                          }
                          return const Text('');
                        },
                        reservedSize: 20,
                      ),
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  lineBarsData: [
                    // Income Line
                    LineChartBarData(
                      spots: incomeSpots,
                      isCurved: true,
                      color: AppColors.primaryAccent,
                      barWidth: 3,
                      isStrokeCapRound: true,
                      dotData: const FlDotData(show: false),
                      belowBarData: BarAreaData(
                        show: true,
                        color: AppColors.primaryAccent.withOpacity(0.08),
                      ),
                    ),
                    // Expense Line
                    LineChartBarData(
                      spots: expenseSpots,
                      isCurved: true,
                      color: AppColors.textMuted,
                      barWidth: 2,
                      isStrokeCapRound: true,
                      dotData: const FlDotData(show: false),
                      belowBarData: BarAreaData(
                        show: false,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLegendItem(String label, Color color) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
        ),
      ],
    );
  }
}
