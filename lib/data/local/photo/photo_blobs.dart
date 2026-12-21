import 'dart:typed_data';

import 'photo_blobs_io.dart' if (dart.library.js_interop) 'photo_blobs_web.dart' as impl;

/// 그림 바이트를 이름으로 넣고 꺼내는 곳. 모바일은 앱 전용 폴더의 파일, 웹은 브라우저 저장소.
abstract interface class PhotoBlobs {
  factory PhotoBlobs() = impl.PlatformPhotoBlobs;

  Future<Uint8List?> read(String name);
  Future<void> write(String name, Uint8List bytes);
  Future<void> delete(String name);
}
