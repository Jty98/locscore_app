import 'dart:async';

/// 마지막 호출 뒤 [delay] 동안 조용하면 한 번만 실행한다(주소 도움말 300ms).
class Debouncer {
  Debouncer(this.delay);

  final Duration delay;
  Timer? _timer;

  void call(void Function() action) {
    _timer?.cancel();
    _timer = Timer(delay, action);
  }

  void cancel() => _timer?.cancel();
}
