import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_client_provider.dart';
import '../../../core/network/endpoints.dart';
import '../domain/income_model.dart';

class IncomeRepository {
  final ApiClient _apiClient;

  IncomeRepository(this._apiClient);

  Future<List<IncomeModel>> getIncomes() async {
    final response = await _apiClient.dio.get(Endpoints.income);
    if (response.statusCode == 200) {
      final list = response.data as List;
      return list.map((item) => IncomeModel.fromJson(item as Map<String, dynamic>)).toList();
    }
    throw Exception('Failed to load incomes');
  }

  Future<bool> createIncome(double amount, String category, DateTime date, String source, String description) async {
    final response = await _apiClient.dio.post(
      Endpoints.income,
      data: {
        'amount': amount,
        'category': category,
        'date': "${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}",
        'source': source,
        'description': description,
      },
    );
    return response.statusCode == 201;
  }

  Future<bool> deleteIncome(int id) async {
    final response = await _apiClient.dio.delete('${Endpoints.income}$id/');
    return response.statusCode == 204;
  }
}

final incomeRepositoryProvider = Provider<IncomeRepository>((ref) {
  return IncomeRepository(ref.watch(apiClientProvider));
});

final incomesProvider = FutureProvider.autoDispose<List<IncomeModel>>((ref) {
  return ref.watch(incomeRepositoryProvider).getIncomes();
});
