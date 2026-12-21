import 'dart:convert';
import 'dart:typed_data';

import 'package:shared_preferences/shared_preferences.dart';

import 'photo_blobs.dart';

/// 웹: 브라우저 저장소(localStorage, 보통 5MB)에 base64 로. 가득 차면 쓰기에서 오류가 난다.
class PlatformPhotoBlobs implements PhotoBlobs {
  final _prefs = SharedPreferencesAsync();
  static const _prefix = 'place_photo_blob_v1:';

  @override
  Future<Uint8List?> read(String name) async {
    final s = await _prefs.getString('$_prefix$name');
    return s == null ? null : base64Decode(s);
  }

  @override
  Future<void> write(String name, Uint8List bytes) => _prefs.setString('$_prefix$name', base64Encode(bytes));

  @override
  Future<void> delete(String name) => _prefs.remove('$_prefix$name');
}
