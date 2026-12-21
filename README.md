# locscore_app

창업할 자리를 고르면, 공공데이터로 추정한 **업종별 3년 생존 확률**을 보여 주는 앱입니다.
iOS · Android · 웹에서 하나의 Flutter 코드로 동작합니다.

## 주요 기능

- **한 곳 보기**: 주소 검색·지도 탭·내 위치로 자리를 고르면, 그 자리의 업종별 생존 확률과 업종 평균 대비 차이를 보여 줍니다.
- **업종 상세**: 등급 막대, 강점·약점, 주변 같은 업종 밀집도, 가게 크기별 폐업률, 대형점포와의 거리, 근처의 더 유리한 자리를 볼 수 있습니다.
- **여러 곳 비교**: 2~5곳을 담아 업종별로 어느 자리가 나은지 순위로 비교합니다.
- **지도 레이어**: 배달 상권, 업종에 유리한 구역, 지역 평균 폐업률을 지도 위에 표시합니다.
- **내 업종·즐겨찾기·가게 크기**: 기기에 저장해 두고, 다음 조회에 바로 반영합니다.

> 결과는 공공데이터로 추정한 참고용입니다. 임대료, 운영 방식 같은 요인은 반영되지 않습니다.

## 실행

```bash
cp env/dev.example.json env/dev.json   # API_BASE, NAVER_MAP_CLIENT_ID 입력
flutter run -d chrome --dart-define-from-file=env/dev.json
```

- 지도는 [네이버 지도 SDK](https://www.ncloud.com/product/applicationService/maps)를 씁니다. 키가 없어도 주소 검색은 됩니다.
- 웹에서 지도를 띄우려면 네이버 클라우드 콘솔에 `http://localhost`를 등록해야 합니다. 포트는 넣지 않습니다.

## 기술 스택

Flutter · Riverpod · go_router · dio · flutter_naver_map

## 구조

```
lib/core          설정, 네트워크, 테마
lib/data          API 호출, DTO, 저장소 구현, 캐시
lib/domain        엔티티, 저장소 인터페이스, 유스케이스 (순수 Dart)
lib/presentation  상태(Riverpod Notifier), 화면 문구
lib/ui            화면, 위젯, 지도, 라우터
```

레이어 간 의존 규칙은 `test/architecture_test.dart`가 검사합니다.

## 다른 앱에 모듈로 넣기

`package:locscore_app/locscore.dart` 하나만 import하면 됩니다. 호스트 앱이 Riverpod을 쓰지 않아도 됩니다.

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
