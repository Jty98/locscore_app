/// 모델 검증 보고서(2026-12-14, 자료 기준일 2026-12-10, 설정 90efcda51295)에서 옮긴 숫자.
/// 서버가 주는 값이 아니라 앱에 적어 둔 값이다 — 모델을 다시 학습하면 이 파일을 고친다.
/// 음식점 입지 전용 모델(앱의 입지 점수) 기준.
abstract final class ModelFacts {
  static const reportDate = '2026-12-14';

  /// 한 번도 보지 않은 최근 개업 가게(테스트 구간) 수.
  static const testShops = 160848;

  /// 모델 점수 순 10구간별 실제 3년 생존율(나쁘게 본 10% → 좋게 본 10%).
  static const survivalByDecile = [0.415, 0.559, 0.597, 0.614, 0.644, 0.666, 0.685, 0.712, 0.743, 0.791];

  /// 예측 확률 순 10구간에서 '예측한 비율'과 '실제 비율'의 차이 중 가장 큰 값(%p). 테스트 구간, 입지 모델.
  static const maxGapPp = 0.9;

  /// 같은 자리에서 최근 5년간 폐업한 가게 수별, 새 가게의 3년 폐업률(2015~2019 개업 427,125곳).
  static const closeBySiteHistory = [
    (label: '폐업 0곳', closed3y: 0.284),
    (label: '1곳', closed3y: 0.311),
    (label: '2곳', closed3y: 0.328),
    (label: '3곳 이상', closed3y: 0.406),
  ];

  /// 이 자리의 5년 폐업 수가 드는 칸(0~3).
  static int siteHistoryIndex(int closed5y) => closed5y >= 3 ? 3 : (closed5y < 0 ? 0 : closed5y);
}
