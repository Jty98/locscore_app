import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/error/failure.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/entities/place_photo.dart';
import '../../presentation/photos/place_photos_notifier.dart';
import '../../util/lat_lng.dart';
import 'section_card.dart';

/// 자리 결과 화면의 "현장 사진" 카드. 자리마다 한 장, 이 기기에만 저장.
class PlacePhotoCard extends ConsumerStatefulWidget {
  const PlacePhotoCard({super.key, required this.placeKey, this.position});

  final String placeKey;

  /// 이 자리 좌표(현장에서 찍었는지 볼 때).
  final LatLng? position;

  @override
  ConsumerState<PlacePhotoCard> createState() => _PlacePhotoCardState();
}

class _PlacePhotoCardState extends ConsumerState<PlacePhotoCard> {
  bool _busy = false;

  Future<void> _pick(ImageSource source) async {
    setState(() => _busy = true);
    try {
      final ok = await pickPlacePhoto(context, ref, widget.placeKey, source, position: widget.position);
      if (ok && mounted) _snack('사진을 저장했어요');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _remove() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('사진을 지울까요?'),
        content: const Text('이 기기에서 사진이 지워져요. 되돌릴 수 없어요.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('취소')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('지우기')),
        ],
      ),
    );
    if (yes != true) return;
    await ref.read(placePhotosProvider.notifier).remove(widget.placeKey);
    if (mounted) _snack('사진을 지웠어요');
  }

  void _snack(String msg) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(msg)));

  @override
  Widget build(BuildContext context) {
    final photo = ref.watch(placePhotoProvider(widget.placeKey));
    return Card(
      clipBehavior: Clip.antiAlias,
      child: AnimatedSize(
        duration: const Duration(milliseconds: 200),
        alignment: Alignment.topCenter,
        child: photo == null ? _empty(context) : _filled(context, photo),
      ),
    );
  }

  /// 사진이 없을 때: 한 줄(결과가 아래로 밀리지 않게).
  Widget _empty(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 10, 12),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(color: AppTheme.brandSoft, shape: BoxShape.circle),
            child: const Icon(Icons.add_a_photo_outlined, color: AppTheme.seed, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('현장 사진 남기기', style: t.titleSmall),
                const Caption('이 기기에만 저장돼요'),
              ],
            ),
          ),
          if (_busy)
            const Padding(
              padding: EdgeInsets.all(12),
              child: SizedBox.square(dimension: 24, child: CircularProgressIndicator(strokeWidth: 2.5)),
            )
          else ...[
            IconButton.filledTonal(
              tooltip: '사진 찍기',
              onPressed: () => _pick(ImageSource.camera),
              icon: const Icon(Icons.photo_camera_outlined),
            ),
            IconButton.filledTonal(
              tooltip: '앨범에서 고르기',
              onPressed: () => _pick(ImageSource.gallery),
              icon: const Icon(Icons.photo_library_outlined),
            ),
          ],
        ],
      ),
    );
  }

  Widget _filled(BuildContext context, PlacePhoto photo) {
    final full = ref.watch(placePhotoFullProvider(widget.placeKey));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AspectRatio(
          aspectRatio: 16 / 10,
          child: Stack(
            fit: StackFit.expand,
            children: [
              ColoredBox(
                color: AppTheme.neutralSoft,
                child: switch (full.value) {
                  final b? => GestureDetector(
                    onTap: () => showPlacePhoto(context, widget.placeKey),
                    child: Image.memory(b, fit: BoxFit.cover, gaplessPlayback: true),
                  ),
                  _ when full.isLoading => const Center(child: CircularProgressIndicator()),
                  _ => const Center(child: Icon(Icons.broken_image_outlined, color: AppTheme.ink3)),
                },
              ),
              if (_busy)
                const ColoredBox(
                  color: Color(0x66000000),
                  child: Center(child: CircularProgressIndicator()),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(AppTheme.pad, 6, 4, 6),
          child: Row(
            children: [
              if (photo.onSite == true) ...[const _OnSiteChip(), const SizedBox(width: 8)],
              Expanded(child: Caption(photoCaption(photo))),
              PopupMenuButton<String>(
                tooltip: '사진 메뉴',
                enabled: !_busy,
                icon: const Icon(Icons.more_horiz_rounded),
                onSelected: (v) => switch (v) {
                  'camera' => _pick(ImageSource.camera),
                  'gallery' => _pick(ImageSource.gallery),
                  'remove' => _remove(),
                  _ => null,
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'camera', child: Text('다시 찍기')),
                  PopupMenuItem(value: 'gallery', child: Text('앨범에서 바꾸기')),
                  PopupMenuItem(value: 'remove', child: Text('사진 지우기')),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _OnSiteChip extends StatelessWidget {
  const _OnSiteChip();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(color: AppTheme.goodSoft, borderRadius: BorderRadius.circular(99)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.place_rounded, size: 14, color: AppTheme.good),
        const SizedBox(width: 2),
        Text(
          '현장 사진',
          style: Theme.of(context).textTheme.labelSmall?.copyWith(color: AppTheme.good, fontWeight: FontWeight.w700),
        ),
      ],
    ),
  );
}

/// "2026.12.14 · 직접 찍음"
String photoCaption(PlacePhoto p) {
  final d = p.savedAt;
  String two(int n) => n.toString().padLeft(2, '0');
  return '${d.year}.${two(d.month)}.${two(d.day)} · ${p.fromCamera ? '직접 찍음' : '앨범에서 추가'}';
}

/// 사진을 고르거나 찍어 저장한다. 저장했으면 true. 오류는 스낵바로 알린다.
Future<bool> pickPlacePhoto(
  BuildContext context,
  WidgetRef ref,
  String placeKey,
  ImageSource source, {
  LatLng? position,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  void say(String m) => messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(m)));
  try {
    final x = await ImagePicker().pickImage(
      source: source,
      maxWidth: 2048,
      maxHeight: 2048,
      imageQuality: 90,
      requestFullMetadata: false, // iOS: 앨범 전체 권한을 묻지 않는다
    );
    if (x == null) return false; // 취소
    final bytes = await x.readAsBytes();
    await ref
        .read(placePhotosProvider.notifier)
        .save(placeKey, bytes, fromCamera: source == ImageSource.camera, placePosition: position);
    return true;
  } on PlatformException catch (e) {
    debugPrint('[photos] picker: ${e.code} ${e.message}');
    say(switch (e.code) {
      'camera_access_denied' => '카메라 권한이 없어요. 설정에서 이 앱의 카메라를 허용해 주세요.',
      'photo_access_denied' => '사진 권한이 없어요. 설정에서 이 앱의 사진 접근을 허용해 주세요.',
      _ => source == ImageSource.camera ? '카메라를 열지 못했어요.' : '앨범을 열지 못했어요.',
    });
  } on Failure catch (e) {
    say(e.message);
  } catch (e) {
    debugPrint('[photos] $e');
    say('사진을 저장하지 못했어요.');
  }
  return false;
}

/// 목록용 작은 사진. 사진이 없으면 [placeholder] 가 참일 때만 빈 칸을 그린다. 누르면 크게 본다.
class PlaceThumb extends ConsumerWidget {
  const PlaceThumb({super.key, required this.placeKey, this.size = 48, this.placeholder = false, this.gap = 0});

  final String placeKey;
  final double size;
  final bool placeholder;

  /// 그려질 때만 오른쪽에 두는 간격(사진이 없으면 자리도 차지하지 않게).
  final double gap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bytes = ref.watch(placeThumbProvider(placeKey)).value;
    final r = BorderRadius.circular(size >= 44 ? 10 : 8);
    if (bytes == null) {
      if (!placeholder) return const SizedBox.shrink();
      return Container(
        width: size,
        height: size,
        margin: EdgeInsets.only(right: gap),
        decoration: BoxDecoration(color: AppTheme.neutralSoft, borderRadius: r),
        child: Icon(Icons.storefront_outlined, size: size * 0.45, color: AppTheme.ink3),
      );
    }
    return Padding(
      padding: EdgeInsets.only(right: gap),
      child: Semantics(
        button: true,
        label: '현장 사진 크게 보기',
        child: GestureDetector(
          onTap: () => showPlacePhoto(context, placeKey),
          child: ClipRRect(
            borderRadius: r,
            child: Image.memory(bytes, width: size, height: size, fit: BoxFit.cover, gaplessPlayback: true),
          ),
        ),
      ),
    );
  }
}

/// 사진 크게 보기(두 손가락으로 키우기).
Future<void> showPlacePhoto(BuildContext context, String placeKey) => showDialog<void>(
  context: context,
  barrierColor: Colors.black87,
  builder: (_) => _PhotoViewer(placeKey: placeKey),
);

class _PhotoViewer extends ConsumerWidget {
  const _PhotoViewer({required this.placeKey});

  final String placeKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final full = ref.watch(placePhotoFullProvider(placeKey));
    final photo = ref.watch(placePhotoProvider(placeKey));
    return Dialog.fullscreen(
      backgroundColor: Colors.black,
      child: Stack(
        children: [
          Positioned.fill(
            child: switch (full.value) {
              final b? => InteractiveViewer(
                maxScale: 5,
                child: Center(child: Image.memory(b, fit: BoxFit.contain)),
              ),
              _ => const Center(child: CircularProgressIndicator()),
            },
          ),
          SafeArea(
            child: Row(
              children: [
                IconButton(
                  tooltip: '닫기',
                  color: Colors.white,
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(context),
                ),
                if (photo != null)
                  Expanded(
                    child: Text(
                      photoCaption(photo) + (photo.onSite == true ? ' · 현장' : ''),
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
