import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:locscore_app/core/di/providers.dart';
import 'package:locscore_app/core/error/failure.dart';
import 'package:locscore_app/data/local/device_location.dart';
import 'package:locscore_app/data/local/photo/photo_blobs.dart';
import 'package:locscore_app/data/local/photo/photo_codec.dart';
import 'package:locscore_app/data/local/photo/photo_store.dart';
import 'package:locscore_app/presentation/photos/place_photos_notifier.dart';
import 'package:locscore_app/util/lat_lng.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../support/fake_repository.dart';

/// GPS·방향(6 = 90° 돌림)이 든 가로 사진.
Uint8List jpegWithGps({int w = 3000, int h = 2000}) {
  final i = img.Image(width: w, height: h);
  img.fill(i, color: img.ColorRgb8(200, 120, 40));
  i.exif.imageIfd.orientation = 6;
  i.exif.gpsIfd['GPSLatitudeRef'] = img.IfdValueAscii('N');
  i.exif.gpsIfd['GPSLatitude'] = img.IfdValueRational.list([img.Rational(37, 1), img.Rational(33, 1), img.Rational(59, 1)]);
  final bytes = img.encodeJpg(i);
  expect(img.decodeJpg(bytes)!.exif.gpsIfd.isEmpty, isFalse, reason: '시험 사진에 GPS 가 들어 있어야 한다');
  return bytes;
}

class MemBlobs implements PhotoBlobs {
  final m = <String, Uint8List>{};
  bool failWrites = false;
  @override
  Future<Uint8List?> read(String name) async => m[name];
  @override
  Future<void> write(String name, Uint8List bytes) async {
    if (failWrites) throw Exception('disk full');
    m[name] = bytes;
  }

  @override
  Future<void> delete(String name) async => m.remove(name);
}

class FixedLocation extends DeviceLocation {
  const FixedLocation(this.here);
  final LatLng? here;
  @override
  Future<LatLng?> quick({bool askPermission = true}) async => here;
}

void main() {
  setUp(() => SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty());

  test('줄이고 방향을 반영하고 EXIF(GPS)를 지운다', () async {
    final out = await PhotoCodec.encode(jpegWithGps());
    final full = img.decodeJpg(out.full)!;
    final thumb = img.decodeJpg(out.thumb)!;
    expect((full.width, full.height), (853, 1280)); // 세로로 돌아감, 긴 변 1280
    expect(thumb.height, PhotoCodec.thumbEdge);
    expect(full.exif.isEmpty, isTrue);
    expect(thumb.exif.isEmpty, isTrue);
    expect(full.exif.gpsIfd.isEmpty, isTrue);
  });

  test('그림이 아니면 PhotoFailure', () async {
    final s = PhotoStore(SharedPreferencesAsync(), blobs: MemBlobs());
    await expectLater(s.save('a:x', Uint8List.fromList([1, 2, 3]), fromCamera: false), throwsA(isA<PhotoFailure>()));
    expect(await s.loadAll(), isEmpty);
  });

  test('저장 → 다시 읽기 → 지우기', () async {
    final blobs = MemBlobs();
    final s = PhotoStore(SharedPreferencesAsync(), blobs: blobs);
    const key = 'a:서울특별시 중구 세종대로 110';
    await s.save(key, jpegWithGps(w: 400, h: 300), fromCamera: true, onSite: true);

    final again = PhotoStore(SharedPreferencesAsync(), blobs: blobs); // 앱 다시 켬
    final all = await again.loadAll();
    expect(all[key]!.fromCamera, isTrue);
    expect(all[key]!.onSite, isTrue);
    expect(await again.thumb(key), isNotNull);
    expect(await again.full(key), isNotNull);

    await again.remove(key);
    expect(await again.loadAll(), isEmpty);
    expect(blobs.m, isEmpty);
  });

  test('저장 공간이 없으면 PhotoFailure, 정보도 남기지 않는다', () async {
    final s = PhotoStore(SharedPreferencesAsync(), blobs: MemBlobs()..failWrites = true);
    await expectLater(s.save('a:x', jpegWithGps(w: 40, h: 30), fromCamera: false), throwsA(isA<PhotoFailure>()));
    expect(await s.loadAll(), isEmpty);
  });

  test('파일 이름은 열쇠마다 다르고 경로 글자가 없다', () {
    final a = PhotoStore.blobName('c:37.654200,127.056800');
    final b = PhotoStore.blobName('a:서울특별시 중구 세종대로 110');
    expect(a, isNot(b));
    expect(RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(a) && RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(b), isTrue);
  });

  group('현장 사진 표시', () {
    const place = LatLng(37.5666, 126.9784);
    Future<bool?> saveAt(LatLng? here, {bool fromCamera = true}) async {
      final repo = FakePhotoRepository();
      final k = ProviderContainer(overrides: [
        photoRepositoryProvider.overrideWithValue(repo),
        deviceLocationProvider.overrideWithValue(FixedLocation(here)),
      ]);
      addTearDown(k.dispose);
      await k.read(placePhotosProvider.future);
      await k.read(placePhotosProvider.notifier).save('k', Uint8List(1), fromCamera: fromCamera, placePosition: place);
      expect(k.read(placePhotoProvider('k')), isNotNull);
      return k.read(placePhotoProvider('k'))!.onSite;
    }

    test('100m 안에서 찍으면 현장', () async => expect(await saveAt(const LatLng(37.5674, 126.9784)), isTrue));
    test('1km 떨어지면 아님', () async => expect(await saveAt(const LatLng(37.5756, 126.9784)), isFalse));
    test('위치를 모르면 null', () async => expect(await saveAt(null), isNull));
    test('앨범 사진은 위치를 보지 않는다', () async => expect(await saveAt(place, fromCamera: false), isNull));
  });

  test('거리 계산', () {
    expect(distanceMeters(const LatLng(37.5666, 126.9784), const LatLng(37.5756, 126.9784)), closeTo(1000, 10));
  });
}
