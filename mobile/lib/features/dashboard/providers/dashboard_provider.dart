import 'package:dio/dio.dart';
import '../../../core/api_client.dart';
import '../../../core/constants.dart';
import '../../../core/session_notifier.dart';
import '../models/dashboard_stats_model.dart';

class DashboardProvider extends SessionNotifier {

  DashboardStatsModel? _stats;
  bool _isLoading = false;
  String? _errorMessage;

  DashboardStatsModel? get stats => _stats;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> fetchStats() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await apiClient.dio.get(ApiConstants.dashboardStats);
      if (response.statusCode == 200) {
        _stats = DashboardStatsModel.fromJson(response.data);
      } else {
        _errorMessage = 'Failed to load dashboard statistics';
      }
    } on DioException catch (e) {
      _errorMessage = ApiClient.errorDetail(e, 'Network error fetching dashboard stats');
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
