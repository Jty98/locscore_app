# locscore_app

창업할 자리를 찍으면, 거기서 어떤 업종이 3년 동안 살아남을 확률이 얼마나 되는지 보여 주는 앱이에요.
공공데이터로 추정한 값이고, Flutter 하나로 iOS · Android · 웹을 같이 만들었어요.

## 이런 걸 할 수 있어요

- **한 곳 보기**: 주소를 치거나 지도를 누르면 그 자리의 업종별 생존 확률이 나와요. 업종 평균보다 높은지 낮은지도 같이 보여요.
- **업종 상세**: 등급, 강점·약점, 주변에 같은 업종이 얼마나 몰려 있는지, 가게 크기별 폐업률, 대형점포까지 거리, 근처에 더 나은 자리까지 볼 수 있어요.
- **여러 곳 비교**: 후보 자리를 2~5곳 담으면 업종별로 어디가 제일 나은지 순위를 매겨 줘요.
- **지도 레이어**: 배달 많은 상권, 업종에 유리한 구역, 지역 평균 폐업률을 지도 위에 띄워요.
- **내 업종·즐겨찾기·가게 크기**: 한 번 정해 두면 기기에 저장돼서 다음에 바로 써요.

> 참고용 추정치예요. 임대료나 운영 방식 같은 건 반영돼 있지 않아요.

## 실행해 보기

```bash
cp env/dev.example.json env/dev.json   # API_BASE, NAVER_MAP_CLIENT_ID 채우기
flutter run -d chrome --dart-define-from-file=env/dev.json
```

- 지도는 [네이버 지도 SDK](https://www.ncloud.com/product/applicationService/maps)를 써요. 키가 없어도 주소 검색은 돼요.
- 웹에서 지도를 보려면 네이버 클라우드 콘솔에 `http://localhost`를 등록해 주세요. 포트는 빼고요.

## 쓴 기술

Flutter · Riverpod · go_router · dio · flutter_naver_map

## 폴더 구조

```
lib/core          설정, 네트워크, 테마
lib/data          API 호출, DTO, 저장소 구현, 캐시
lib/domain        엔티티, 저장소 인터페이스, 유스케이스 (순수 Dart)
lib/presentation  상태(Riverpod Notifier), 화면 문구
lib/ui            화면, 위젯, 지도, 라우터
```

레이어끼리 지켜야 할 의존 방향은 `test/architecture_test.dart`에서 검사해요.

## 다른 앱에 넣기

`package:locscore_app/locscore.dart` 하나만 import하면 돼요. 호스트 앱이 Riverpod을 안 써도 괜찮아요.

```dart
const config = LocscoreConfig(apiBase: 'https://…', naverMapClientId: '…');

await Locscore.init(config);
runApp(LocscoreScope(config: config, child: const HostApp()));

GoRouter(routes: [
  ...hostRoutes,
  ...locscoreRoutes(basePath: '/locscore', wrap: LocscoreScope.wrap),
]);
```

## 테스트

```bash
flutter test
```
