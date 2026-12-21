import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/error/failure.dart';
import '../../../domain/entities/place_photo.dart';
import '../../../domain/repositories/photo_repository.dart';
import 'photo_blobs.dart';
import 'photo_codec.dart';

/// 자리 사진: 그림은 [PhotoBlobs], 정보는 shared_preferences 에 JSON. 서버로 보내지 않는다.
class PhotoStore implements PhotoRepository {
  PhotoStore(this._prefs, {PhotoBlobs? blobs, Future<EncodedPhoto> Function(Uint8List)? encode})
      : _blobs = blobs ?? PhotoBlobs(),
        _encode = encode ?? PhotoCodec.encode;

  final SharedPreferencesAsync _prefs;
  final PhotoBlobs _blobs;
  final Future<EncodedPhoto> Function(Uint8List) _encode;
  static const _key = 'place_photos_v1';

  /// 장소 열쇠(한글·쉼표 포함)를 파일 이름으로. 되돌릴 수 있고 겹치지 않는다.
  static String blobName(String placeKey) => base64Url.encode(utf8.encode(placeKey)).replaceAll('=', '');

  @override
  Future<Map<String, PlacePhoto>> loadAll() async {
    final raw = await _prefs.getString(_key);
    if (raw == null) return const {};
    try {
      final m = (jsonDecode(raw) as Map).cast<String, dynamic>();
      return {
        for (final e in m.entries) e.key: ?decode(e.key, (e.value as Map).cast<String, dynamic>()),
      };
    } catch (e) {
      debugPrint('[photos] 읽기 실패, 비움: $e');
      return const {};
    }
  }

  @override
  Future<Uint8List?> thumb(String placeKey) => _blobs.read('${blobName(placeKey)}_t');

  @override
  Future<Uint8List?> full(String placeKey) => _blobs.read(blobName(placeKey));

  @override
  Future<PlacePhoto> save(String placeKey, Uint8List original, {required bool fromCamera, bool? onSite}) async {
    final EncodedPhoto enc;
    try {
      enc = await _encode(original);
    } catch (e) {
      debugPrint('[photos] 변환 실패: $e');
      throw const PhotoFailure('이 사진은 읽을 수 없어요. 다른 사진을 골라 주세요.');
    }
    final name = blobName(placeKey);
    try {
      await _blobs.write(name, enc.full);
      await _blobs.write('${name}_t', enc.thumb);
    } catch (e) {
      debugPrint('[photos] 저장 실패: $e');
      await _blobs.delete(name).catchError((_) {});
      throw PhotoFailure(kIsWeb
          ? '브라우저 저장 공간이 부족해요. 다른 자리 사진을 몇 장 지운 뒤 다시 해 주세요.'
          : '사진을 저장하지 못했어요. 기기 저장 공간을 확인해 주세요.');
    }
    final p = PlacePhoto(placeKey: placeKey, savedAt: DateTime.now(), fromCamera: fromCamera, onSite: onSite);
    final all = {...await loadAll(), placeKey: p};
    await _writeMeta(all);
    return p;
  }

  @override
  Future<void> remove(String placeKey) async {
    final all = {...await loadAll()}..remove(placeKey);
    await _writeMeta(all);
    final name = blobName(placeKey);
    await _blobs.delete(name);
    await _blobs.delete('${name}_t');
  }

  Future<void> _writeMeta(Map<String, PlacePhoto> all) =>
      _prefs.setString(_key, jsonEncode({for (final e in all.entries) e.key: encode(e.value)}));

  static Map<String, dynamic> encode(PlacePhoto p) => {
        'at': p.savedAt.toIso8601String(),
        'cam': p.fromCamera,
        if (p.onSite != null) 'site': p.onSite,
      };

  static PlacePhoto? decode(String key, Map<String, dynamic> j) {
    final at = DateTime.tryParse(j['at'] as String? ?? '');
    if (at == null) return null;
    return PlacePhoto(placeKey: key, savedAt: at, fromCamera: j['cam'] == true, onSite: j['site'] as bool?);
  }
}
