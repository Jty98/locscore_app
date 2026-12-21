# locscore_app

창업할 자리 찍으면 업종별 3년 생존 확률 보여 주는 앱.
공공데이터 기반 추정치, Flutter 하나로 iOS · Android · 웹 같이 만듦.

## 기능

- **한 곳 보기**: 주소 치거나 지도 누르면 그 자리 업종별 생존 확률 나옴. 업종 평균 대비 높고 낮음도 같이 보임
- **업종 상세**: 등급, 강점·약점, 같은 업종 밀집도, 가게 크기별 폐업률, 대형점포 거리, 근처 더 나은 자리까지 확인 가능
- **여러 곳 비교**: 후보 2~5곳 담으면 업종별로 어디가 제일 나은지 순위 매겨 줌
- **지도 레이어**: 배달 상권, 업종에 유리한 구역, 지역 평균 폐업률 지도 위에 표시
- **내 업종·즐겨찾기·가게 크기**: 한 번 정하면 기기에 저장돼서 다음에 바로 씀

> 참고용 추정치임. 임대료·운영 방식 같은 건 반영 안 됨

## 실행

```bash
cp env/dev.example.json env/dev.json   # API_BASE, NAVER_MAP_CLIENT_ID 채우기
flutter run -d chrome --dart-define-from-file=env/dev.json
```

- 지도는 [네이버 지도 SDK](https://www.ncloud.com/product/applicationService/maps) 사용. 키 없어도 주소 검색은 됨
- 웹에서 지도 띄우려면 네이버 클라우드 콘솔에 `http://localhost` 등록하면 됨 (포트는 빼고)

## 기술 스택

Flutter · Riverpod · go_router · dio · flutter_naver_map

## 폴더 구조

```
lib/core          설정, 네트워크, 테마
lib/data          API 호출, DTO, 저장소 구현, 캐시
lib/domain        엔티티, 저장소 인터페이스, 유스케이스 (순수 Dart)
lib/presentation  상태(Riverpod Notifier), 화면 문구
lib/ui            화면, 위젯, 지도, 라우터
```

레이어 간 의존 방향은 `test/architecture_test.dart`에서 검사함

## 다른 앱에 넣기

`package:locscore_app/locscore.dart` 하나만 import하면 됨. 호스트 앱이 Riverpod 안 써도 됨

```dart
const config = LocscoreConfig(apiBase: 'https://…', naverMapClientId: '…');

await Locscore.init(config);
runApp(LocscoreScope(config: config, child: const HostApp()));

GoRouter(routes: [
  ...hostRoutes,
  ...locscoreRoutes(basePath: '/locscore', wrap: LocscoreScope.wrap),
]);
```
