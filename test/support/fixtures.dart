import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';

/// test/fixtures 의 서버 실제 응답(2026-12-14, 로컬 서버에서 받음).
String fixtureText(String name) => File('test/fixtures/$name').readAsStringSync();
dynamic fixture(String name) => jsonDecode(fixtureText(name));
Map<String, dynamic> fixtureMap(String name) => (fixture(name) as Map).cast<String, dynamic>();

/// 경로·질의 → (상태, 본문). 부른 기록을 남긴다.
class FakeAdapter implements HttpClientAdapter {
  FakeAdapter(this.route, {this.delay = Duration.zero});

  final (int, String)? Function(RequestOptions o) route;

  /// 응답 전에 기다림(요청 끊기 시험).
  final Duration delay;
  final calls = <Uri>[];

  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<List<int>>? requestStream, Future<void>? cancelFuture) async {
    calls.add(o.uri);
    if (delay > Duration.zero) {
      await Future.any([Future<void>.delayed(delay), ?cancelFuture]);
      if (o.cancelToken?.isCancelled ?? false) throw DioException.requestCancelled(requestOptions: o, reason: 'cancel');
    }
    final r = route(o);
    if (r == null) {
      throw DioException.connectionError(requestOptions: o, reason: 'offline');
    }
    return ResponseBody.fromString(r.$2, r.$1, headers: {
      Headers.contentTypeHeader: ['application/json; charset=utf-8'],
    });
  }

  @override
  void close({bool force = false}) {}
}
