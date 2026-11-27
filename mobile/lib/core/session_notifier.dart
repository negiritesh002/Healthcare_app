import 'package:flutter/foundation.dart';
import 'api_client.dart';

abstract class SessionNotifier extends ChangeNotifier {
  final apiClient = ApiClient();
  bool _disposed = false;

  bool get isDisposed => _disposed;

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    apiClient.dio.close(force: true);
    super.dispose();
  }
}
