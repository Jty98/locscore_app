import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../config/app_config.dart';

/// 시간 제한 10초, 연결 실패·5xx 재시도 1회(새벽 새 판 재시작 대비), 개발 빌드만 로그.
/// gzip 은 모바일(dart:io)·웹(브라우저)이 알아서 받는다.
Dio createDio(LocscoreConfig config) {
  final dio = Dio(BaseOptions(
    baseUrl: config.apiBase,
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 10),
    sendTimeout: kIsWeb ? null : const Duration(seconds: 10),
    responseType: ResponseType.json,
    headers: {'Accept': 'application/json'},
  ));
  dio.interceptors.add(RetryOnceInterceptor(dio));
  if (config.verboseLog) {
    dio.interceptors.add(LogInterceptor(requestBody: false, responseBody: false, logPrint: (o) => debugPrint('[api] $o')));
  }
  return dio;
}

/// 연결 실패·시간 초과·5xx(503 제외) 를 한 번만 다시 부른다.
class RetryOnceInterceptor extends Interceptor {
  RetryOnceInterceptor(this._dio, {this.wait = const Duration(milliseconds: 800)});

  final Dio _dio;
  final Duration wait;
  static const _key = 'retried';

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    final opts = err.requestOptions;
    if (opts.extra[_key] == true || !_shouldRetry(err)) return handler.next(err);
    opts.extra[_key] = true;
    await Future<void>.delayed(wait);
    try {
      handler.resolve(await _dio.fetch<dynamic>(opts));
    } on DioException catch (e) {
      handler.next(e);
    }
  }

  bool _shouldRetry(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionError:
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.receiveTimeout:
        return true;
      case DioExceptionType.badResponse:
        final c = e.response?.statusCode ?? 0;
        return c >= 500 && c != 503;
      default:
        return false;
    }
  }
}
