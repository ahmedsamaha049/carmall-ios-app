import 'package:dio/dio.dart';
import '../constants/api_constants.dart';
import '../services/session_service.dart';

/// عميل الشبكة المركزي الموحد للمنظومة
/// يعتمد على نمط Singleton ويدير التوكنات وطابور الطلبات المتزامنة (QueuedInterceptorsWrapper)
class ApiClient {
  static final ApiClient _instance = ApiClient._internal();
  static ApiClient get instance => _instance;

  late final Dio dio;

  ApiClient._internal() {
    dio = Dio(
      BaseOptions(
        baseUrl: ApiConstants.baseUrl,
        connectTimeout: const Duration(seconds: 20),
        receiveTimeout: const Duration(seconds: 30),
        sendTimeout: const Duration(seconds: 60),
        headers: ApiConstants.defaultHeaders,
      ),
    );

    _setupInterceptors();
  }

  void _setupInterceptors() {
    dio.interceptors.add(
      QueuedInterceptorsWrapper(
        onRequest: (options, handler) async {
          // 1. عند إرسال FormData (رفع الصور) يجب إزالة Content-Type: application/json ليقوم Dio بضبط multipart/form-data تلقائياً
          if (options.data is FormData) {
            options.headers.remove('Content-Type');
            options.contentType = null;
          }
          // 2. حقن توكن المصادقة المشفر تلقائياً من SessionService
          final token = await SessionService.getToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          return handler.next(options);
        },
        onResponse: (response, handler) {
          return handler.next(response);
        },
        onError: (DioException error, handler) async {
          // 2. معالجة انتهاء صلاحية الجلسة (401 Unauthorized) دون إسقاط الطلبات المتزامنة
          if (error.response?.statusCode == 401) {
            final refreshToken = await SessionService.getRefreshToken();
            
            // في حال توفر روت تجديد التوكن
            if (refreshToken != null && refreshToken.isNotEmpty) {
              try {
                final refreshDio = Dio(BaseOptions(
                  baseUrl: ApiConstants.baseUrl,
                  headers: ApiConstants.defaultHeaders,
                ));
                final refreshResponse = await refreshDio.post(
                  '/refresh-token',
                  data: {'refresh_token': refreshToken},
                );

                if (refreshResponse.statusCode == 200 && refreshResponse.data['access_token'] != null) {
                  final newToken = refreshResponse.data['access_token'];
                  final currentUser = await SessionService.getUser() ?? {};
                  await SessionService.saveSession(
                    token: newToken,
                    user: currentUser,
                    refreshToken: refreshResponse.data['refresh_token'] ?? refreshToken,
                  );

                  // إعادة محاولة الطلب الأصلي بالتوكن الجديد
                  final options = error.requestOptions;
                  options.headers['Authorization'] = 'Bearer $newToken';
                  final cloneReq = await dio.fetch(options);
                  return handler.resolve(cloneReq);
                }
              } catch (_) {
                // فشل التجديد -> مسح الجلسة
                await SessionService.clearSession();
              }
            }
          }

          return handler.next(error);
        },
      ),
    );
  }

  // دوال الاختصار السريعة (Convenience methods)
  static Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) {
    return _instance.dio.get<T>(
      path,
      queryParameters: queryParameters,
      options: options,
      cancelToken: cancelToken,
    );
  }

  static Future<Response<T>> post<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) {
    return _instance.dio.post<T>(
      path,
      data: data,
      queryParameters: queryParameters,
      options: options,
      cancelToken: cancelToken,
    );
  }

  static Future<Response<T>> put<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) {
    return _instance.dio.put<T>(
      path,
      data: data,
      queryParameters: queryParameters,
      options: options,
      cancelToken: cancelToken,
    );
  }

  static Future<Response<T>> delete<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) {
    return _instance.dio.delete<T>(
      path,
      data: data,
      queryParameters: queryParameters,
      options: options,
      cancelToken: cancelToken,
    );
  }
}

