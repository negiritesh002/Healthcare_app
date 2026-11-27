import 'package:dio/dio.dart';
import 'constants.dart';
import 'secure_storage.dart';

class ApiClient {
  late final Dio dio;
  final SecureStorageService _storage = SecureStorageService();

  static String errorDetail(DioException error, String fallback) {
    final data = error.response?.data;
    final detail = data is Map ? data['detail'] : null;
    return detail is String ? detail : fallback;
  }

  ApiClient({String? baseUrl}) {
    dio = Dio(
      BaseOptions(
        baseUrl: baseUrl ?? ApiConstants.baseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    // Request interceptor to attach JWT token
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          try {
            final token = await _storage.getToken();
            if (token != null && token.isNotEmpty) {
              options.headers['Authorization'] = 'Bearer $token';
            }
            handler.next(options);
          } catch (error, stackTrace) {
            handler.reject(
              DioException(
                requestOptions: options,
                error: error,
                stackTrace: stackTrace,
              ),
            );
          }
        },
        onError: (DioException error, handler) async {
          // Handle 401 Unauthorized globally if token expires
          try {
            if (error.response?.statusCode == 401) {
              final token = await _storage.getToken();
              if (token != null &&
                  error.requestOptions.headers['Authorization'] ==
                      'Bearer $token') {
                await _storage.clearAll();
              }
            }
          } catch (_) {
            // Preserve the original API error if secure storage is unavailable.
          } finally {
            handler.next(error);
          }
        },
      ),
    );
  }
}
