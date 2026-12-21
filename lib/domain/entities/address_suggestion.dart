/// 주소 입력 도움말 후보.
class AddressSuggestion {
  const AddressSuggestion({required this.sido, required this.sgg, required this.road, required this.address});

  final String sido;
  final String sgg;
  final String road;
  final String address;

  /// 건물번호까지 있는 주소인가(그대로 조회 가능). 아니면 번호를 더 입력받는다.
  bool get hasBuildingNumber => RegExp(r'\d+(-\d+)?$').hasMatch(address.trim()) && address.trim() != road;
}
