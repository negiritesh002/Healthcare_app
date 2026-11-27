import 'package:dio/dio.dart';
import '../../../core/api_client.dart';
import '../../../core/constants.dart';
import '../../../core/session_notifier.dart';

class AIAssistantProvider extends SessionNotifier {
  final List<Map<String, String>> _chatMessages = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<Map<String, String>> get chatMessages => _chatMessages;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> sendQuery(String userQuery) async {
    final queryText = userQuery.trim();
    if (queryText.isEmpty || _isLoading) return;

    final historyStart = _chatMessages.length < 4
        ? 0
        : _chatMessages.length - 4;
    final history = _chatMessages.sublist(historyStart);
    _chatMessages.add({'role': 'user', 'content': queryText});
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await apiClient.dio.post(
        ApiConstants.aiMedicineQuery,
        options: Options(receiveTimeout: const Duration(seconds: 25)),
        data: {'message': queryText, 'conversation_history': history},
      );

      if (response.statusCode == 200) {
        final reply = response.data['reply'] as String;
        _chatMessages.add({'role': 'assistant', 'content': reply});
      } else {
        _errorMessage = 'Failed to get response from AI Assistant';
      }
    } on DioException catch (e) {
      _errorMessage = ApiClient.errorDetail(
        e,
        'Network error querying AI Assistant',
      );
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clearChat() {
    _chatMessages.clear();
    notifyListeners();
  }
}
