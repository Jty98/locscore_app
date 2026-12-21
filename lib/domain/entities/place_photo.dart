/// 사용자가 남긴 자리 사진 한 장의 정보(그림 자체는 저장소에서 따로 읽는다).
/// 자리마다 한 장. 기기 안에만 두고 서버로 보내지 않는다.
class PlacePhoto {
  const PlacePhoto({required this.placeKey, required this.savedAt, required this.fromCamera, this.onSite});

  /// [PlaceQuery.key] — 즐겨찾기·비교 화면과 같은 열쇠.
  final String placeKey;
  final DateTime savedAt;

  /// 앱에서 바로 찍었나(아니면 앨범에서 골랐다).
  final bool fromCamera;

  /// 찍을 때 기기 위치가 이 자리에서 가까웠나. 모르면 null(앨범·위치 권한 없음).
  final bool? onSite;

  /// 찍은 곳이 이 거리(m) 안이면 현장 사진으로 본다.
  static const onSiteMeters = 150.0;
}
