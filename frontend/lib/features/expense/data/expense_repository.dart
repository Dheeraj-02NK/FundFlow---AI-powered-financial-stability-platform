import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_client_provider.dart';
import '../../../core/network/endpoints.dart';
import '../domain/expense_model.dart';

class ExpenseRepository {
  final ApiClient _apiClient;

  ExpenseRepository(this._apiClient);

  Future<List<ExpenseModel>> getExpenses() async {
    final response = await _apiClient.dio.get(Endpoints.expense);
    if (response.statusCode == 200) {
      final list = response.data as List;
      return list.map((item) => ExpenseModel.fromJson(item as Map<String, dynamic>)).toList();
    }
    throw Exception('Failed to load expenses');
  }

  Future<bool> createExpense(double amount, String category, DateTime date, String description) async {
    final response = await _apiClient.dio.post(
      Endpoints.expense,
      data: {
        'amount': amount,
        'category': category,
        'date': "${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}",
        'description': description,
      },
    );
    return response.statusCode == 201;
  }

  Future<bool> deleteExpense(int id) async {
    final response = await _apiClient.dio.delete('${Endpoints.expense}$id/');
    return response.statusCode == 204;
  }
}

final expenseRepositoryProvider = Provider<ExpenseRepository>((ref) {
  return ExpenseRepository(ref.watch(apiClientProvider));
});

final expensesProvider = FutureProvider.autoDispose<List<ExpenseModel>>((ref) {
  return ref.watch(expenseRepositoryProvider).getExpenses();
});
