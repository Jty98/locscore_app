/// 배달 주문 많은 상권(소상공인365 배달상권) 안인가. 참고 표시, 점수와 무관.
/// [inside] 가 거짓이면 '목록에 없음'일 뿐 '배달 적음'이 아니다 → 화면에 아무것도 보이지 않는다.
class DeliveryZone {
  const DeliveryZone({required this.inside, this.name, required this.basis});

  final bool inside;

  /// "노원역9번 출구"
  final String? name;
  final String basis;
}
