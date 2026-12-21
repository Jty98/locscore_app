import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

/// 저장할 두 그림(크게 보기용·목록용). 둘 다 EXIF(위치·기기 정보)가 없다.
typedef EncodedPhoto = ({Uint8List full, Uint8List thumb});

/// 원본을 돌려 세우고(방향 반영) 줄인 뒤 EXIF 를 모두 지워 JPEG 로 다시 만든다.
/// 모바일은 별도 isolate 에서, 웹은 같은 스레드에서 돈다.
abstract final class PhotoCodec {
  /// 크게 보기 긴 변(px). 웹은 브라우저 저장 공간이 작아 더 작게.
  static int get fullEdge => kIsWeb ? 960 : 1280;
  static const thumbEdge = 360;

  static Future<EncodedPhoto> encode(Uint8List original) =>
      compute(_encode, (bytes: original, fullEdge: fullEdge, quality: kIsWeb ? 72 : 80));

  static EncodedPhoto _encode(({Uint8List bytes, int fullEdge, int quality}) a) {
    final decoded = img.decodeImage(a.bytes);
    if (decoded == null) throw const FormatException('그림 파일을 읽지 못했어요');
    final upright = img.bakeOrientation(decoded);
    final full = _shrink(upright, a.fullEdge)..exif = img.ExifData();
    final thumb = _shrink(full, thumbEdge)..exif = img.ExifData();
    return (full: img.encodeJpg(full, quality: a.quality), thumb: img.encodeJpg(thumb, quality: 72));
  }

  static img.Image _shrink(img.Image src, int edge) {
    if (src.width <= edge && src.height <= edge) return img.Image.from(src);
    return src.width >= src.height
        ? img.copyResize(src, width: edge, interpolation: img.Interpolation.average)
        : img.copyResize(src, height: edge, interpolation: img.Interpolation.average);
  }
}
