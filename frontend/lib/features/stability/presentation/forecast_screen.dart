import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/colors.dart';
import '../data/forecast_repository.dart';

class ForecastScreen extends ConsumerWidget {
  const ForecastScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final forecastAsync = ref.watch(forecastProvider);
    final formatCurrency = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(forecastProvider.future),
        color: AppColors.primaryAccent,
        backgroundColor: AppColors.card,
        child: forecastAsync.when(
          data: (data) {
            final points = data.forecast;
            if (points.isEmpty) return const Center(child: Text('No forecast points found'));

            List<FlSpot> baseSpots = [];
            List<FlSpot> optSpots = [];
            List<FlSpot> pessSpots = [];

            for (int i = 0; i < points.length; i++) {
              final pt = points[i];
              baseSpots.add(FlSpot(i.toDouble(), pt.base));
              optSpots.add(FlSpot(i.toDouble(), pt.optimistic));
              pessSpots.add(FlSpot(i.toDouble(), pt.pessimistic));
            }

            final finalBase = points.last.base;
            final finalOpt = points.last.optimistic;
            final finalPess = points.last.pessimistic;

            return SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Irregular Cash Flow Projections',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontSize: 18),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Simulated runway over the next 90 days. Projections adapt dynamically based on your income variance.',
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 13, height: 1.4),
                  ),
                  const SizedBox(height: 24),
                  
                  // Triple line chart
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('90-Day Trajectory', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                              Row(
                                children: [
                                  _buildLegendDot('Optimistic', AppColors.aiAccent),
                                  const SizedBox(width: 8),
                                  _buildLegendDot('Base', AppColors.primaryAccent),
                                  const SizedBox(width: 8),
                                  _buildLegendDot('Pessimistic', AppColors.danger),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          SizedBox(
                            height: 200,
                            child: LineChart(
                              LineChartData(
                                gridData: const FlGridData(show: false),
                                borderData: FlBorderData(show: false),
                                titlesData: FlTitlesData(
                                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                  leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                  bottomTitles: AxisTitles(
                                    sideTitles: SideTitles(
                                      showTitles: true,
                                      getTitlesWidget: (val, meta) {
                                        int index = val.toInt();
                                        if (index >= 0 && index < points.length) {
                                          return Text(
                                            index == 0 ? 'Today' : '${points[index].day}d',
                                            style: const TextStyle(color: AppColors.textMuted, fontSize: 11),
                                          );
                                        }
                                        return const Text('');
                                      },
                                      reservedSize: 24,
                                    ),
                                  ),
                                ),
                                lineBarsData: [
                                  // Optimistic
                                  LineChartBarData(
                                    spots: optSpots,
                                    isCurved: true,
                                    color: AppColors.aiAccent,
                                    barWidth: 2,
                                    dotData: const FlDotData(show: false),
                                  ),
                                  // Base
                                  LineChartBarData(
                                    spots: baseSpots,
                                    isCurved: true,
                                    color: AppColors.primaryAccent,
                                    barWidth: 3,
                                    dotData: const FlDotData(show: false),
                                  ),
                                  // Pessimistic
                                  LineChartBarData(
                                    spots: pessSpots,
                                    isCurved: true,
                                    color: AppColors.danger,
                                    barWidth: 2,
                                    dotData: const FlDotData(show: false),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  
                  // Summary cards
                  Text('90-Day Balances', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 16)),
                  const SizedBox(height: 12),
                  
                  // Base Scenario Card
                  _buildScenarioCard(
                    context,
                    title: 'Expected (Base Scenario)',
                    amount: formatCurrency.format(finalBase),
                    color: AppColors.primaryAccent,
                    description: 'Based on your monthly average income and expenses.',
                  ),
                  const SizedBox(height: 12),
                  
                  // Optimistic Card
                  _buildScenarioCard(
                    context,
                    title: 'Best-case (Optimistic)',
                    amount: formatCurrency.format(finalOpt),
                    color: AppColors.aiAccent,
                    description: 'If you secure projects at your best-month income level.',
                  ),
                  const SizedBox(height: 12),
                  
                  // Pessimistic Card
                  _buildScenarioCard(
                    context,
                    title: 'Worst-case (Pessimistic)',
                    amount: formatCurrency.format(finalPess),
                    color: AppColors.danger,
                    description: 'If work slows down and you hit your worst-month income.',
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            );
          },
          loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primaryAccent)),
          error: (err, stack) => Center(child: Text('Error loading forecasts: $err')),
        ),
      ),
    );
  }

  Widget _buildLegendDot(String label, Color color) {
    return Row(
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(color: AppColors.textMuted, fontSize: 10),
        ),
      ],
    );
  }

  Widget _buildScenarioCard(
    BuildContext context, {
    required String title,
    required String amount,
    required Color color,
    required String description,
  }) {
    return Card(
      color: AppColors.secondaryCard,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 11, height: 1.3),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Text(
              amount,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
