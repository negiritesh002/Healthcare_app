import 'package:flutter/foundation.dart';

class ApiConstants {
  static const _configuredBaseUrl = String.fromEnvironment('API_BASE_URL');

  static String get baseUrl {
    if (_configuredBaseUrl.isNotEmpty) {
      return _configuredBaseUrl.replaceFirst(RegExp(r'/+$'), '');
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000';
    }
    return 'http://localhost:8000';
  }

  static String get wsBaseUrl {
    final uri = Uri.parse(baseUrl);
    return uri.replace(scheme: uri.scheme == 'https' ? 'wss' : 'ws').toString();
  }

  static const String sendOtp = '/auth/send-otp';
  static const String verifyOtp = '/auth/verify-otp';
  static const String signup = '/auth/signup';
  static const String me = '/auth/me';
  static const String dashboardStats = '/dashboard/stats';
  static const String patients = '/patients';
  static const String appointments = '/appointments';
  static const String labOrders = '/lab/orders';
  static const String medicines = '/pharmacy/medicines';
  static const String prescriptions = '/pharmacy/prescriptions';
  static const String nurses = '/nurses';
  static const String ambulanceUnits = '/ambulance/units';
  static const String ambulanceDispatch = '/ambulance/dispatch';
  static const String conversations = '/messaging/conversations';
  static const String aiMedicineQuery = '/ai/medicine-query';
  static const String doctors = '/doctors';
}
