import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../../core/error/failure.dart';
import '../../util/lat_lng.dart';

/// 기기 위치(가게 자리를 찾을 때만, 서버에 저장하지 않음).
class DeviceLocation {
  const DeviceLocation();

  /// 앱 시작 때 지도 첫 위치용. 오류를 내지 않고 못 구하면 null.
  /// 최근 위치(빠름)가 있으면 먼저 쓰고, 없으면 현재 위치를 짧게(8초) 기다린다.
  /// [askPermission] 이 참이면 처음 한 번 권한을 묻는다(거부하면 다시 묻지 않는다).
  Future<LatLng?> quick({bool askPermission = true}) async {
    try {
      if (kIsWeb && Uri.base.scheme != 'https' && Uri.base.host != 'localhost') return null;
      if (!kIsWeb && !await Geolocator.isLocationServiceEnabled()) return null;
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied && askPermission) perm = await Geolocator.requestPermission();
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) return null;
      if (!kIsWeb) {
        final last = await Geolocator.getLastKnownPosition();
        if (last != null) return LatLng(last.latitude, last.longitude);
      }
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.medium, timeLimit: Duration(seconds: 8)),
      );
      return LatLng(p.latitude, p.longitude);
    } catch (_) {
      return null;
    }
  }

  Future<LatLng> current() async {
    if (kIsWeb && Uri.base.scheme != 'https' && Uri.base.host != 'localhost') {
      throw const LocationFailure('웹에서는 https 에서만 내 위치를 쓸 수 있어요. 주소를 입력하거나 지도에서 골라 주세요.');
    }
    if (!kIsWeb && !await Geolocator.isLocationServiceEnabled()) {
      throw const LocationFailure('기기의 위치 서비스가 꺼져 있어요.');
    }
    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
    if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
      throw const LocationFailure('위치 권한이 없어요. 주소를 입력하거나 지도에서 골라 주세요.');
    }
    try {
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 15)),
      );
      return LatLng(p.latitude, p.longitude);
    } catch (_) {
      throw const LocationFailure('내 위치를 찾지 못했어요.');
    }
  }
}
