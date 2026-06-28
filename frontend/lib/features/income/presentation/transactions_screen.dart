import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/colors.dart';
import '../data/income_repository.dart';
import '../../expense/data/expense_repository.dart';
import '../../dashboard/data/dashboard_repository.dart';

class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _deleteIncome(int id) async {
    final success = await ref.read(incomeRepositoryProvider).deleteIncome(id);
    if (success && mounted) {
      ref.invalidate(incomesProvider);
      ref.invalidate(dashboardMetricsProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Income record deleted'), backgroundColor: AppColors.success),
      );
    }
  }

  void _deleteExpense(int id) async {
    final success = await ref.read(expenseRepositoryProvider).deleteExpense(id);
    if (success && mounted) {
      ref.invalidate(expensesProvider);
      ref.invalidate(dashboardMetricsProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Expense record deleted'), backgroundColor: AppColors.success),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final incomesAsync = ref.watch(incomesProvider);
    final expensesAsync = ref.watch(expensesProvider);
    final formatCurrency = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);
    final formatDate = DateFormat('MMM dd, yyyy');

    return Scaffold(
      body: Column(
        children: [
          // Segmented Tab Selector
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: TabBar(
              controller: _tabController,
              indicator: BoxDecoration(
                color: AppColors.secondaryCard,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
              ),
              indicatorSize: TabBarIndicatorSize.tab,
              dividerColor: Colors.transparent,
              labelColor: Colors.white,
              unselectedLabelColor: AppColors.textMuted,
              labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              tabs: const [
                Tab(text: 'Incomes'),
                Tab(text: 'Expenses'),
              ],
            ),
          ),
          
          // Tab Views
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                // Incomes Tab
                incomesAsync.when(
                  data: (incomes) => incomes.isEmpty
                      ? _buildEmptyState('No income recorded yet')
                      : ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                          itemCount: incomes.length,
                          separatorBuilder: (context, index) => const Divider(color: AppColors.border, height: 1),
                          itemBuilder: (context, index) {
                            final inc = incomes[index];
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: CircleAvatar(
                                backgroundColor: AppColors.success.withOpacity(0.1),
                                child: const Icon(Icons.arrow_downward_rounded, color: AppColors.success, size: 18),
                              ),
                              title: Text(
                                inc.source.isNotEmpty ? inc.source : inc.categoryDisplay,
                                style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 14),
                              ),
                              subtitle: Text(
                                "${formatDate.format(inc.date)} • ${inc.categoryDisplay}",
                                style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '+${formatCurrency.format(inc.amount)}',
                                    style: const TextStyle(color: AppColors.success, fontWeight: FontWeight.bold, fontSize: 14),
                                  ),
                                  const SizedBox(width: 8),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline_rounded, color: AppColors.textMuted, size: 18),
                                    onPressed: () => _deleteIncome(inc.id),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                  loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primaryAccent)),
                  error: (err, stack) => _buildErrorState(err.toString()),
                ),
                
                // Expenses Tab
                expensesAsync.when(
                  data: (expenses) => expenses.isEmpty
                      ? _buildEmptyState('No expenses recorded yet')
                      : ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                          itemCount: expenses.length,
                          separatorBuilder: (context, index) => const Divider(color: AppColors.border, height: 1),
                          itemBuilder: (context, index) {
                            final exp = expenses[index];
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: CircleAvatar(
                                backgroundColor: AppColors.danger.withOpacity(0.1),
                                child: const Icon(Icons.arrow_upward_rounded, color: AppColors.danger, size: 18),
                              ),
                              title: Text(
                                exp.description.isNotEmpty ? exp.description : exp.categoryDisplay,
                                style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 14),
                              ),
                              subtitle: Text(
                                "${formatDate.format(exp.date)} • ${exp.categoryDisplay}",
                                style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '-${formatCurrency.format(exp.amount)}',
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                                  ),
                                  const SizedBox(width: 8),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline_rounded, color: AppColors.textMuted, size: 18),
                                    onPressed: () => _deleteExpense(exp.id),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                  loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primaryAccent)),
                  error: (err, stack) => _buildErrorState(err.toString()),
                ),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildEmptyState(String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.receipt_long_rounded, color: AppColors.textMuted, size: 48),
          const SizedBox(height: 12),
          Text(message, style: const TextStyle(color: AppColors.textSecondary)),
        ],
      ),
    );
  }

  Widget _buildErrorState(String error) {
    return Center(
      child: Text('Error loading activity: $error', style: const TextStyle(color: AppColors.danger)),
    );
  }
}
