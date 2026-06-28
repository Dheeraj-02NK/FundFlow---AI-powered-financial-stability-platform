import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_client_provider.dart';
import '../../../core/network/endpoints.dart';

class EmergencyFundRepository {
  final ApiClient _apiClient;

  EmergencyFundRepository(this._apiClient);

  Future<bool> updateEmergencyFund(double target, double current, double contribution) async {
    final response = await _apiClient.dio.put(
      Endpoints.emergencyFund,
      data: {
        'target_amount': target,
        'current_amount': current,
        'monthly_contribution': contribution,
      },
    );
    return response.statusCode == 200;
  }
}

final emergencyFundRepositoryProvider = Provider<EmergencyFundRepository>((ref) {
  return EmergencyFundRepository(ref.watch(apiClientProvider));
});
