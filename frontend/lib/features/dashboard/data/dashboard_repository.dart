import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_client_provider.dart';
import '../../../core/network/endpoints.dart';
import '../domain/dashboard_metrics.dart';

class DashboardRepository {
  final ApiClient _apiClient;

  DashboardRepository(this._apiClient);

  Future<DashboardMetrics> fetchMetrics() async {
    final response = await _apiClient.dio.get(Endpoints.dashboard);
    if (response.statusCode == 200) {
      return DashboardMetrics.fromJson(response.data as Map<String, dynamic>);
    } else {
      throw Exception('Failed to load dashboard metrics');
    }
  }
}

final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) {
  return DashboardRepository(ref.watch(apiClientProvider));
});

final dashboardMetricsProvider = FutureProvider.autoDispose<DashboardMetrics>((ref) async {
  final repo = ref.watch(dashboardRepositoryProvider);
  return repo.fetchMetrics();
});
