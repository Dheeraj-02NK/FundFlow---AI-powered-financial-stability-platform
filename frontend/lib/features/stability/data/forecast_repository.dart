import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_client_provider.dart';
import '../../../core/network/endpoints.dart';

class ForecastModel {
  final double startingCash;
  final double monthlyAverageIncome;
  final double monthlyAverageExpense;
  final List<ForecastPoint> forecast;

  ForecastModel({
    required this.startingCash,
    required this.monthlyAverageIncome,
    required this.monthlyAverageExpense,
    required this.forecast,
  });

  factory ForecastModel.fromJson(Map<String, dynamic> json) {
    return ForecastModel(
      startingCash: (json['starting_cash'] as num).toDouble(),
      monthlyAverageIncome: (json['monthly_average_income'] as num).toDouble(),
      monthlyAverageExpense: (json['monthly_average_expense'] as num).toDouble(),
      forecast: (json['forecast'] as List)
          .map((item) => ForecastPoint.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }
}

class ForecastPoint {
  final int day;
  final double base;
  final double optimistic;
  final double pessimistic;

  ForecastPoint({
    required this.day,
    required this.base,
    required this.optimistic,
    required this.pessimistic,
  });

  factory ForecastPoint.fromJson(Map<String, dynamic> json) {
    return ForecastPoint(
      day: json['day'] as int,
      base: (json['base'] as num).toDouble(),
      optimistic: (json['optimistic'] as num).toDouble(),
      pessimistic: (json['pessimistic'] as num).toDouble(),
    );
  }
}

class ForecastRepository {
  final ApiClient _apiClient;

  ForecastRepository(this._apiClient);

  Future<ForecastModel> getForecast() async {
    final response = await _apiClient.dio.get(Endpoints.forecast);
    if (response.statusCode == 200) {
      return ForecastModel.fromJson(response.data as Map<String, dynamic>);
    }
    throw Exception('Failed to load forecasts');
  }
}

final forecastRepositoryProvider = Provider<ForecastRepository>((ref) {
  return ForecastRepository(ref.watch(apiClientProvider));
});

final forecastProvider = FutureProvider.autoDispose<ForecastModel>((ref) {
  return ref.watch(forecastRepositoryProvider).getForecast();
});
