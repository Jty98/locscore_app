import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

import 'photo_blobs.dart';

/// 앱 전용 폴더(다른 앱·사진 앨범에서 보이지 않음)의 place_photos/ 아래 파일.
class PlatformPhotoBlobs implements PhotoBlobs {
  Directory? _dir;

  Future<Directory> _folder() async {
    if (_dir != null) return _dir!;
    final d = Directory('${(await getApplicationSupportDirectory()).path}/place_photos');
    if (!await d.exists()) await d.create(recursive: true);
    return _dir = d;
  }

  Future<File> _file(String name) async => File('${(await _folder()).path}/$name.jpg');

  @override
  Future<Uint8List?> read(String name) async {
    final f = await _file(name);
    return await f.exists() ? f.readAsBytes() : null;
  }

  @override
  Future<void> write(String name, Uint8List bytes) async {
    final f = await _file(name);
    final tmp = File('${f.path}.tmp');
    await tmp.writeAsBytes(bytes, flush: true);
    await tmp.rename(f.path);
  }

  @override
  Future<void> delete(String name) async {
    final f = await _file(name);
    if (await f.exists()) await f.delete();
  }
}
