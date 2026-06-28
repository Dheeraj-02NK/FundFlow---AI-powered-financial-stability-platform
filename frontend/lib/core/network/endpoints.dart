class Endpoints {
  // Use 10.0.2.2 for Android emulator, 127.0.0.1 for desktop/web/physical device
  static String baseUrl = 'http://127.0.0.1:8000/api';
  
  static const String register = '/auth/register/';
  static const String login = '/auth/login/';
  static const String refresh = '/auth/refresh/';
  static const String me = '/auth/me/';
  
  static const String income = '/income/';
  static const String expense = '/expense/';
  
  static const String emergencyFund = '/emergency-fund/';
  static const String dashboard = '/dashboard/';
  static const String forecast = '/forecast/';
  static const String aiCoach = '/ai/coach/';
}
