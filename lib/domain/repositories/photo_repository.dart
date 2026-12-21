import 'dart:typed_data';

import '../entities/place_photo.dart';

/// 자리 사진 저장소 약속(기기 안). data 층이 구현한다.
abstract interface class PhotoRepository {
  /// 모든 사진 정보(열쇠 → 정보).
  Future<Map<String, PlacePhoto>> loadAll();

  /// 목록용 작은 그림. 없으면 null.
  Future<Uint8List?> thumb(String placeKey);

  /// 크게 보는 그림. 없으면 null.
  Future<Uint8List?> full(String placeKey);

  /// 원본을 줄이고 위치 정보(EXIF)를 지운 뒤 저장한다. 같은 자리 사진은 바꾼다.
  Future<PlacePhoto> save(String placeKey, Uint8List original, {required bool fromCamera, bool? onSite});

  Future<void> remove(String placeKey);
}
