import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'endpoints.dart';

class ApiClient {
  late final Dio dio;

  ApiClient() {
    dio = Dio(BaseOptions(
      baseUrl: Endpoints.baseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
      contentType: 'application/json',
    ));

    // Request & Interceptor hooks
    dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final prefs = await SharedPreferences.getInstance();
        final token = prefs.getString('access_token');
        if (token != null) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        return handler.next(options);
      },
      onError: (DioException error, handler) async {
        // Handle Token Refresh on 401 Unauthorized
        if (error.response?.statusCode == 401 && 
            error.requestOptions.path != Endpoints.login && 
            error.requestOptions.path != Endpoints.register) {
          
          final refreshed = await _attemptTokenRefresh();
          if (refreshed) {
            // Retry the original request
            final prefs = await SharedPreferences.getInstance();
            final token = prefs.getString('access_token');
            error.requestOptions.headers['Authorization'] = 'Bearer $token';
            
            // Re-execute
            final response = await dio.fetch(error.requestOptions);
            return handler.resolve(response);
          }
        }
        return handler.next(error);
      },
    ));
  }

  Future<bool> _attemptTokenRefresh() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final refreshToken = prefs.getString('refresh_token');
      if (refreshToken == null) return false;

      // Create a fresh Dio instance to avoid recursive loops
      final refreshDio = Dio(BaseOptions(baseUrl: Endpoints.baseUrl));
      final response = await refreshDio.post(
        Endpoints.refresh,
        data: {'refresh': refreshToken},
      );

      if (response.statusCode == 200) {
        final newAccess = response.data['access'];
        await prefs.setString('access_token', newAccess);
        return true;
      }
    } catch (e) {
      // Refresh token expired or network issue, clear credentials
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('access_token');
      await prefs.remove('refresh_token');
    }
    return false;
  }
}
