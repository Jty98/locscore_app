import 'area_profile.dart';
import 'biz_base.dart';
import 'biz_flow.dart';
import 'cluster.dart';
import 'evidence.dart';
import 'large_store.dart';
import 'size_score.dart';
import 'site.dart';

/// 한 자리 · 한 업종의 결과.
class BizScore {
  const BizScore({
    required this.code,
    required this.name,
    required this.score,
    required this.grade,
    required this.pSurvive3y,
    this.vsTypicalPp,
    required this.basis,
    required this.strengths,
    required this.weaknesses,
    this.base,
    this.sidoRank,
    this.site,
    this.access,
    this.area,
    this.typicalP,
    this.flow,
    this.cluster,
    this.crowd,
    this.largeStore,
    this.size,
    this.evidence,
    required this.dataDate,
    required this.modelVersion,
  });

  final String code;
  final String name;

  /// 0~100. 같은 업종 안의 순위 — 업종끼리 비교 금지.
  final double score;
  final String grade;

  /// 3년 뒤에도 영업 중일 확률(0~1).
  final double pSurvive3y;

  /// 그 업종 보통 가게보다 몇 %p. 업종끼리 비교는 이 값으로.
  final double? vsTypicalPp;

  /// headline.basis — 그대로 작게 표시.
  final String basis;
  final List<Factor> strengths;
  final List<Factor> weaknesses;
  final BizBase? base;
  final SidoRank? sidoRank;
  final Site? site;
  final Access? access;
  final AreaProfile? area;
  final double? typicalP;

  /// 반경 500m 같은 업종 개업·폐업(센 숫자). 없으면 null.
  final BizFlow? flow;

  /// 업종별 밀집 효과(참고 통계). 표본이 적은 업종은 null.
  final Cluster? cluster;

  /// 이 자리의 같은 업종 밀집 경고. 옛 서버면 null.
  final Crowd? crowd;

  /// 대형점포 근처 효과(참고 통계). 없으면 null.
  final LargeStore? largeStore;

  /// 예정 면적을 넣었을 때만. 있으면(available) 위 점수·확률이 이미 면적 반영 값이다.
  final SizeScore? size;

  /// 위 점수가 면적 반영 값인가.
  bool get sizeApplied => size?.available ?? false;

  /// 점수 근거 약함 표시(옆 칸 값 여부 포함). 옛 서버면 null.
  final Evidence? evidence;

  bool get weakEvidence => evidence?.weak ?? false;
  final String dataDate;
  final String modelVersion;
}

class Factor {
  const Factor({required this.text, required this.effectPp});

  final String text;
  final double effectPp;
}

/// 같은 시·도 안 위치(0~100).
class SidoRank {
  const SidoRank({required this.sido, required this.score, required this.n});

  final String sido;
  final double score;
  final int n;
}
